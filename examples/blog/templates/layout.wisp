{% params string title, Visitor visitor, string notice = "" %}
{% import Visitor from "../visitor" %}
<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>{{ title }}</title>
<link rel="stylesheet" href="/static/style.css">
<link rel="alternate" type="application/rss+xml" title="A small blog" href="/feed.xml">
</head>
<body>
<header>
<a class="name" href="/">A small blog</a>
<nav>
{% if visitor->author %}
<a href="/admin">Posts</a>
<a href="/admin/new">Write</a>
<form method="post" action="/logout"><button>Log out</button></form>
{% else %}
<a href="/login">Log in</a>
{% endif %}
</nav>
</header>
<main>
{% if notice != "" %}
<p class="notice" role="status">{{ notice }}</p>
{% endif %}
{% block content %}{% endblock %}
</main>
</body>
</html>
