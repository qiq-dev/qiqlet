{# The guestbook. After changing this, run: qiq wisp build #}
{% params Entry[] entries, Form<NewEntry> form %}
{% import Entry, NewEntry from "../entries" %}
{% import Form from "github.com/qiq-dev/qiqlet/forms" %}
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>Guestbook</title>
<link rel="stylesheet" href="/static/style.css">
</head>
<body>
<h1>Guestbook</h1>
<form method="post" action="/">
<label>Name <input name="name" value="{{ form->text("name") }}" maxlength="50" required></label>
{% if form->error("name") != null %}
<p class="error">Name {{ form->error("name") }}</p>
{% endif %}
<label>Message <textarea name="message" rows="3" maxlength="500" required>{{ form->text("message") }}</textarea></label>
{% if form->error("message") != null %}
<p class="error">Message {{ form->error("message") }}</p>
{% endif %}
<button>Sign</button>
</form>
{% for entry in entries %}
<article>
<h2>{{ entry->name }}</h2>
<p>{{ entry->message | nl2br }}</p>
</article>
{% else %}
<p>Nobody has written anything yet.</p>
{% endfor %}
</body>
</html>
