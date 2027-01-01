<%@ page import="grails.util.GrailsUtil" contentType="text/html;charset=UTF-8" %>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Grails demo</title>
  <style>
    :root { color-scheme: light dark; }
    body { font: 1rem/1.5 system-ui, sans-serif; max-width: 40rem; margin: 3rem auto; padding: 0 1rem; }
    dl { display: grid; grid-template-columns: max-content 1fr; gap: .25rem 1.5rem; }
    dt { font-weight: 600; }
    dd { margin: 0; }
    form { display: flex; flex-wrap: wrap; gap: .5rem; align-items: center; }
    input { flex: 1; min-width: 12rem; }
    input, button { font: inherit; padding: .4rem .6rem; }
    time { opacity: .7; font-size: .875rem; }
  </style>
</head>
<body>
  <h1>Grails demo</h1>
  <dl>
    <dt>Grails</dt><dd>${GrailsUtil.grailsVersion}</dd>
    <dt>Groovy</dt><dd>${GroovySystem.version}</dd>
    <dt>Java</dt><dd>${System.getProperty('java.version')}</dd>
    <dt>Database</dt><dd>${database}</dd>
  </dl>
  <h2>Notes</h2>
  <form action="/notes" method="post">
    <label for="text">Note</label>
    <input id="text" name="text" type="text" maxlength="200" required>
    <button>Add</button>
    <g:if test="${error}"><p>${error}</p></g:if>
  </form>
  <ul>
    <g:each in="${notes}" var="note">
      <li>${note.text} <time datetime="${note.dateCreated.toInstant()}"><g:formatDate date="${note.dateCreated}" format="yyyy-MM-dd HH:mm" timeZone="UTC"/></time></li>
    </g:each>
    <g:if test="${!notes}"><li>No notes yet.</li></g:if>
  </ul>
</body>
</html>
