<%@ page contentType="text/html; charset=UTF-8" session="false" trimDirectiveWhitespaces="true" %>
<%@ taglib prefix="c" uri="jakarta.tags.core" %>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Spring Framework demo</title>
  <style>
    :root { color-scheme: light dark; }
    body { font: 1rem/1.5 system-ui, sans-serif; max-width: 40rem; margin: 3rem auto; padding: 0 1rem; }
    dl { display: grid; grid-template-columns: max-content 1fr; gap: .25rem 1.5rem; }
    dt { font-weight: 600; }
    dd { margin: 0; }
    form { display: flex; flex-wrap: wrap; gap: .5rem; align-items: center; }
    input[type=text] { flex: 1; min-width: 12rem; }
    input, button { font: inherit; padding: .4rem .6rem; }
    time { opacity: .7; font-size: .875rem; }
  </style>
</head>
<body>
  <h1>Spring Framework demo</h1>
  <dl>
    <dt>Spring Framework</dt><dd><c:out value="${spring}"/></dd>
    <dt>Java</dt><dd><c:out value="${java}"/></dd>
    <dt>Database</dt><dd><c:out value="${database}"/></dd>
  </dl>
  <h2>Notes</h2>
  <form action="${pageContext.request.contextPath}/notes" method="post">
    <label for="text">Note</label>
    <input type="text" id="text" name="text" maxlength="200" required>
    <button>Add</button>
    <c:if test="${not empty error}"><p><c:out value="${error}"/></p></c:if>
  </form>
  <ul>
    <c:forEach var="note" items="${notes}">
    <li><c:out value="${note.text}"/> <time datetime="${note.created}"><c:out value="${note.createdText}"/></time></li>
    </c:forEach>
    <c:if test="${empty notes}"><li>No notes yet.</li></c:if>
  </ul>
</body>
</html>
