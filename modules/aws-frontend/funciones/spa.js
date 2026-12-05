// Fallback de la SPA: las rutas sin extensión (/clientes/acme) sirven /index.html y el router de
// la app decide. Lo que tiene extensión (/assets/x.js) va tal cual, así que un fichero que no
// existe da error en vez de HTML con 200.
function handler(event) {
  var request = event.request;
  var ultimo = request.uri.substring(request.uri.lastIndexOf('/') + 1);

  if (ultimo.indexOf('.') === -1) {
    request.uri = '/index.html';
  }

  return request;
}
