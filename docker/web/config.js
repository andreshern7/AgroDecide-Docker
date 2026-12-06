// Configuración del cliente cuando lo sirve el servicio "web" de Docker Compose:
// el navegador llama a la API publicada en el puerto 8080 del host.
(function (global) {
  const config = {
    BACKEND_URL: global.AGRO_BACKEND_URL || "http://localhost:8080",
  };

  if (typeof module !== "undefined" && module.exports) {
    module.exports = config;
  } else {
    global.AgroConfig = config;
  }
})(typeof self !== "undefined" ? self : globalThis);
