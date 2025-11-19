<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
final String DB_HOST = "localhost";
final String DB_NAME = "crudphp";
final String DB_USER = "postgres";  
final String DB_PASS = "Elguapo03";
final int    DB_PORT = 5432;

request.setCharacterEncoding("UTF-8");

String action = request.getParameter("action");
if (action == null || action.trim().isEmpty()) action = "home";
String mensaje = "";

/* Escapar HTML básico para evitar XSS al imprimir valores */
final java.util.function.Function<String,String> h = (s) -> {
    if (s == null) return "";
    return s.replace("&","&amp;").replace("<","&lt;").replace(">","&gt;")
            .replace("\"","&quot;").replace("'","&#x27;");
};

/* Helpers de UI */
final javax.servlet.jsp.JspWriter w = out;

final Runnable nav = () -> {
    String self = h.apply(request.getRequestURI());
    try {
        w.println("<div class=\"nav\">");
        w.println("  <form action=\""+self+"\" method=\"get\"><input type=\"hidden\" name=\"action\" value=\"guardar\"><button type=\"submit\">Guardar</button></form>");
        w.println("  <form action=\""+self+"\" method=\"get\"><input type=\"hidden\" name=\"action\" value=\"consultar\"><button type=\"submit\">Consultar</button></form>");
        w.println("  <form action=\""+self+"\" method=\"get\"><input type=\"hidden\" name=\"action\" value=\"modificar\"><button type=\"submit\">Modificar</button></form>");
        w.println("  <form action=\""+self+"\" method=\"get\"><input type=\"hidden\" name=\"action\" value=\"eliminar\"><button type=\"submit\">Eliminar</button></form>");
        w.println("  <a class=\"btn\" href=\""+self+"\">Principal</a>");
        w.println("</div>");
    } catch (Exception _e) {}
};

final java.sql.Connection[] _connHolder = new java.sql.Connection[1];
final java.util.function.Supplier<java.sql.Connection> getConn = () -> {
    if (_connHolder[0] != null) return _connHolder[0];
    try {
        Class.forName("org.postgresql.Driver");
        String url = "jdbc:postgresql://" + DB_HOST + ":" + DB_PORT + "/" + DB_NAME;
        _connHolder[0] = java.sql.DriverManager.getConnection(url, DB_USER, DB_PASS);
        return _connHolder[0];
    } catch (Exception e) {
        throw new RuntimeException("Error de conexión: " + e.getMessage(), e);
    }
};

final Runnable ensureTable = () -> {
    try (java.sql.Statement st = getConn.get().createStatement()) {
        st.executeUpdate(
          "CREATE TABLE IF NOT EXISTS contactos ("+
          "  clave      VARCHAR(20) PRIMARY KEY,"+
          "  nombre     TEXT NOT NULL,"+
          "  telefono   TEXT NOT NULL,"+
          "  direccion  TEXT NOT NULL"+
          ")"
        );
    } catch (Exception e) {
        throw new RuntimeException("No se pudo asegurar la tabla: " + e.getMessage(), e);
    }
};

/****************** CONEXIÓN + TABLA ******************/
try {
    ensureTable.run();
} catch (RuntimeException fatal) {
%>
<!DOCTYPE html>
<html lang="es"><head><meta charset="UTF-8"><title>Error</title></head>
<body><pre><%= h.apply(fatal.getMessage()) %></pre></body></html>
<%
    return;
}

/****************** HANDLERS POST ******************/
if ("POST".equalsIgnoreCase(request.getMethod())) {
    if ("guardar".equals(action)) {
        String clave = h.apply(request.getParameter("clave") != null ? request.getParameter("clave").trim() : "");
        String nombre = h.apply(request.getParameter("nombre") != null ? request.getParameter("nombre").trim() : "");
        String telefono = h.apply(request.getParameter("telefono") != null ? request.getParameter("telefono").trim() : "");
        String direccion = h.apply(request.getParameter("direccion") != null ? request.getParameter("direccion").trim() : "");
        if (clave.isEmpty() || nombre.isEmpty() || telefono.isEmpty() || direccion.isEmpty()) {
            mensaje = "Todos los campos son obligatorios.";
        } else {
            try (java.sql.PreparedStatement ex = getConn.get().prepareStatement("SELECT 1 FROM contactos WHERE clave = ?")) {
                ex.setString(1, request.getParameter("clave").trim());
                try (java.sql.ResultSet rs = ex.executeQuery()) {
                    if (rs.next()) {
                        mensaje = "La clave ya existe.";
                    } else {
                        try (java.sql.PreparedStatement ins = getConn.get().prepareStatement(
                            "INSERT INTO contactos (clave, nombre, telefono, direccion) VALUES (?,?,?,?)")) {
                            ins.setString(1, request.getParameter("clave").trim());
                            ins.setString(2, request.getParameter("nombre").trim());
                            ins.setString(3, request.getParameter("telefono").trim());
                            ins.setString(4, request.getParameter("direccion").trim());
                            ins.executeUpdate();
                            mensaje = "Registro guardado.";
                        }
                    }
                }
            } catch (Exception e) { mensaje = "Error: " + e.getMessage(); }
        }
    }

    if ("modificar".equals(action)) {
        String clave = request.getParameter("clave") != null ? request.getParameter("clave").trim() : "";
        String nombre = request.getParameter("nombre") != null ? request.getParameter("nombre").trim() : "";
        String telefono = request.getParameter("telefono") != null ? request.getParameter("telefono").trim() : "";
        String direccion = request.getParameter("direccion") != null ? request.getParameter("direccion").trim() : "";
        if (clave.isEmpty() || nombre.isEmpty() || telefono.isEmpty() || direccion.isEmpty()) {
            mensaje = "Todos los campos son obligatorios.";
        } else {
            try (java.sql.PreparedStatement upd = getConn.get().prepareStatement(
                    "UPDATE contactos SET nombre=?, telefono=?, direccion=? WHERE clave=?")) {
                upd.setString(1, nombre);
                upd.setString(2, telefono);
                upd.setString(3, direccion);
                upd.setString(4, clave);
                int n = upd.executeUpdate();
                mensaje = (n > 0) ? "Registro actualizado." : "La clave no existe.";
            } catch (Exception e) { mensaje = "Error: " + e.getMessage(); }
        }
    }

    if ("eliminar".equals(action)) {
        String clave = request.getParameter("clave") != null ? request.getParameter("clave").trim() : "";
        if (clave.isEmpty()) {
            mensaje = "Ingresa una clave.";
        } else {
            try (java.sql.PreparedStatement del = getConn.get().prepareStatement("DELETE FROM contactos WHERE clave=?")) {
                del.setString(1, clave);
                int n = del.executeUpdate();
                mensaje = (n > 0) ? "Registro eliminado." : "La clave no existe.";
            } catch (Exception e) { mensaje = "Error: " + e.getMessage(); }
        }
    }
}
%>
<!DOCTYPE html>
<html lang="es">
<head>
<meta charset="UTF-8" />
<title>CRUD JSP + PostgreSQL (Monolítico)</title>
<meta name="viewport" content="width=device-width, initial-scale=1" />
<style>
body{font-family:system-ui,Arial,sans-serif;margin:24px}
h1{margin:0 0 12px} .nav{display:flex;gap:8px;margin:12px 0;flex-wrap:wrap}
button, input[type=submit]{padding:8px 12px;cursor:pointer}
table{border-collapse:collapse;width:100%;max-width:900px}
th,td{border:1px solid #e1e1e1;padding:8px;text-align:left}
th{background:#f5f5f7}
.notice{background:#f0fff4;border:1px solid #b7f0c0;padding:8px;display:inline-block;margin:8px 0}
.err{background:#fff5f5;border:1px solid #f5b7b7;padding:8px;display:inline-block;margin:8px 0}
form .row{margin:8px 0}
a.btn{display:inline-block;padding:8px 12px;border:1px solid #ddd;text-decoration:none}
</style>
</head>
<body>
<%
/****************** RENDER ******************/
String selfBase = h.apply(request.getRequestURI());

if ("home".equals(action)) {
    long total = 0;
    try (java.sql.Statement st = getConn.get().createStatement();
         java.sql.ResultSet rs = st.executeQuery("SELECT COUNT(*) FROM contactos")) {
        if (rs.next()) total = rs.getLong(1);
    } catch (Exception e) { mensaje = "Error: " + e.getMessage(); }
%>
    <h1>Menú principal (registros: <%= total %>)</h1>
    <%
      nav.run();
    %>
    <p>Usa los botones para realizar cada operación.</p>
<%
} else if ("guardar".equals(action)) {
%>
    <h1>Guardar (crear) registro</h1>
    <%
      nav.run();
      if (!mensaje.isEmpty()) {
          boolean isErr = (mensaje.contains("obligatorios") || mensaje.contains("existe") || mensaje.startsWith("Error"));
    %>
        <div class="<%= isErr ? "err" : "notice" %>"><%= h.apply(mensaje) %></div>
    <% } %>
    <form method="post" action="<%= selfBase %>?action=guardar" autocomplete="off">
      <div class="row"><label>Clave: <input type="text" name="clave" required></label></div>
      <div class="row"><label>Nombre: <input type="text" name="nombre" required></label></div>
      <div class="row"><label>Teléfono: <input type="text" name="telefono" required></label></div>
      <div class="row"><label>Dirección: <input type="text" name="direccion" required></label></div>
      <input type="submit" value="Guardar">
    </form>
<%
} else if ("consultar".equals(action)) {
    String buscada = request.getParameter("clave") != null ? request.getParameter("clave").trim() : "";
%>
    <h1>Consultar registros</h1>
    <%
      nav.run();
    %>
    <form method="get" action="<%= selfBase %>" style="margin-bottom:10px;">
      <input type="hidden" name="action" value="consultar">
      <label>Buscar por clave: <input type="text" name="clave" value="<%= h.apply(buscada) %>"></label>
      <button type="submit">Buscar</button>
      <a class="btn" href="<%= selfBase %>?action=consultar">Ver todos</a>
    </form>
<%
    java.util.List<java.util.Map<String,String>> filas = new java.util.ArrayList<>();
    String sql = (buscada != null && !buscada.isEmpty())
                 ? "SELECT * FROM contactos WHERE clave=? ORDER BY clave"
                 : "SELECT * FROM contactos ORDER BY clave";
    try {
        if (buscada != null && !buscada.isEmpty()) {
            try (java.sql.PreparedStatement ps = getConn.get().prepareStatement(sql)) {
                ps.setString(1, buscada);
                try (java.sql.ResultSet rs = ps.executeQuery()) {
                    while (rs.next()) {
                        java.util.Map<String,String> m = new java.util.HashMap<>();
                        m.put("clave",     rs.getString("clave"));
                        m.put("nombre",    rs.getString("nombre"));
                        m.put("telefono",  rs.getString("telefono"));
                        m.put("direccion", rs.getString("direccion"));
                        filas.add(m);
                    }
                }
            }
        } else {
            try (java.sql.Statement st = getConn.get().createStatement();
                 java.sql.ResultSet rs = st.executeQuery(sql)) {
                while (rs.next()) {
                    java.util.Map<String,String> m = new java.util.HashMap<>();
                    m.put("clave",     rs.getString("clave"));
                    m.put("nombre",    rs.getString("nombre"));
                    m.put("telefono",  rs.getString("telefono"));
                    m.put("direccion", rs.getString("direccion"));
                    filas.add(m);
                }
            }
        }
    } catch (Exception e) {
%>
    <div class="err"><%= h.apply("Error: " + e.getMessage()) %></div>
<%
    }
    if (filas.isEmpty()) {
%>
    <p>No hay registros para mostrar.</p>
<%
    } else {
%>
    <table>
      <tr><th>Clave</th><th>Nombre</th><th>Teléfono</th><th>Dirección</th></tr>
      <%
        for (java.util.Map<String,String> r : filas) {
      %>
      <tr>
        <td><%= h.apply(r.get("clave")) %></td>
        <td><%= h.apply(r.get("nombre")) %></td>
        <td><%= h.apply(r.get("telefono")) %></td>
        <td><%= h.apply(r.get("direccion")) %></td>
      </tr>
      <% } %>
    </table>
<%
    }
} else if ("modificar".equals(action)) {
%>
    <h1>Modificar registro</h1>
    <%
      nav.run();
      if (!mensaje.isEmpty()) {
          boolean isErr = (mensaje.contains("obligatorios") || mensaje.contains("existe") || mensaje.contains("no existe") || mensaje.startsWith("Error"));
    %>
        <div class="<%= isErr ? "err" : "notice" %>"><%= h.apply(mensaje) %></div>
    <% } %>
<%
    String claveGET = request.getParameter("clave") != null ? request.getParameter("clave").trim() : "";
    boolean postEdicion = "POST".equalsIgnoreCase(request.getMethod()) && request.getParameter("nombre") != null;

    if ((claveGET.isEmpty() && (request.getParameter("clave") == null || request.getParameter("clave").isEmpty())) || ("POST".equalsIgnoreCase(request.getMethod()) && !postEdicion)) {
%>
    <form method="get" action="<%= selfBase %>">
      <input type="hidden" name="action" value="modificar">
      <div class="row"><label>Clave a modificar: <input type="text" name="clave" required></label></div>
      <button type="submit">Buscar</button>
    </form>
<%
    } else {
        String clave = !claveGET.isEmpty() ? claveGET : request.getParameter("clave").trim();
        String nn=null, tt=null, dd=null;
        try (java.sql.PreparedStatement ps = getConn.get().prepareStatement("SELECT * FROM contactos WHERE clave=?")) {
            ps.setString(1, clave);
            try (java.sql.ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    nn = rs.getString("nombre");
                    tt = rs.getString("telefono");
                    dd = rs.getString("direccion");
                }
            }
        } catch (Exception e) {
%>
    <div class="err"><%= h.apply("Error: " + e.getMessage()) %></div>
<%
        }
        if (nn == null) {
%>
    <div class="err">No se encontró la clave.</div>
<%
        } else {
%>
    <form method="post" action="<%= selfBase %>?action=modificar" autocomplete="off">
      <div class="row"><label>Clave (no editable): <input type="text" name="clave" value="<%= h.apply(clave) %>" readonly></label></div>
      <div class="row"><label>Nombre: <input type="text" name="nombre" value="<%= h.apply(nn) %>" required></label></div>
      <div class="row"><label>Teléfono: <input type="text" name="telefono" value="<%= h.apply(tt) %>" required></label></div>
      <div class="row"><label>Dirección: <input type="text" name="direccion" value="<%= h.apply(dd) %>" required></label></div>
      <input type="submit" value="Guardar cambios">
    </form>
<%
        }
    }
} else if ("eliminar".equals(action)) {
%>
    <h1>Eliminar registro</h1>
    <%
      nav.run();
      if (!mensaje.isEmpty()) {
          boolean isErr = (mensaje.contains("Ingresa") || mensaje.contains("no existe") || mensaje.startsWith("Error"));
    %>
        <div class="<%= isErr ? "err" : "notice" %>"><%= h.apply(mensaje) %></div>
    <% } %>
    <form method="post" action="<%= selfBase %>?action=eliminar" autocomplete="off">
      <div class="row"><label>Clave a eliminar: <input type="text" name="clave" required></label></div>
      <input type="submit" value="Eliminar">
    </form>
<%
} else {
%>
    <h1>Página no encontrada</h1>
    <%
      nav.run();
    %>
<%
}

/****************** LIMPIEZA ******************/
try { if (_connHolder[0] != null && !_connHolder[0].isClosed()) _connHolder[0].close(); } catch (Exception _e) {}
%>
</body>
</html>
