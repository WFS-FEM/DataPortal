# The portal as a container (issue #10): the route to a host that runs images (UF PubApps with
# Podman, NSF Jetstream2, a cloud VM), kept working while the portal is hosted elsewhere.
# Build it from the deployable folder, not from the repository: the folder carries the pre-rendered
# cache and the preset (scripts/build_deploy.R; the deploy workflow does both):
#   Rscript scripts/build_deploy.R /tmp/site
#   docker build -t wfs-fem-data-portal -f Dockerfile /tmp/site
#   docker run -p 3838:3838 wfs-fem-data-portal          # then http://localhost:3838/
# The data can live outside the image: mount a folder with data/, cache/ and the notes folders and
# name it with -e WFS_PORTAL_DATA=<the mount>. Another preset: -e WFS_PORTAL_CONFIG=config/redtide.R.
FROM rocker/r-ver:4.5.1

# The packages the app imports (shiny, bslib, jsonlite, zip) and the three behind the exports it
# offers when they are installed (ragg: TIFF and JPG; gifski: the animation; ncdf4: the NetCDF file).
# pak installs the system libraries each needs; a font, so that the pictures drawn at run time carry text.
RUN apt-get update \
    && apt-get install -y --no-install-recommends fontconfig fonts-dejavu-core fonts-liberation \
    && rm -rf /var/lib/apt/lists/* \
    && R -q -e 'install.packages("pak"); pkgs <- c("shiny", "bslib", "jsonlite", "zip", "ragg", "gifski", "ncdf4"); pak::pkg_install(pkgs); ok <- vapply(pkgs, requireNamespace, logical(1), quietly = TRUE); if (!all(ok)) stop("not installed: ", paste(pkgs[!ok], collapse = ", "))' \
    && rm -rf /tmp/* /var/lib/apt/lists/*

# The app runs as a user of its own and writes only to the temporary folder.
RUN useradd --create-home --shell /usr/sbin/nologin portal
WORKDIR /app
COPY --chown=portal:portal . /app
USER portal
EXPOSE 3838
CMD ["R", "-q", "-e", "shiny::runApp('/app', host = '0.0.0.0', port = 3838, launch.browser = FALSE)"]
