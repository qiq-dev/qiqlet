{% params int status, string message, Visitor visitor %}
{% import Visitor from "../visitor" %}
{% extends "layout.wisp" with (message, visitor) %}

{% block content %}
<h1>{{ message }}</h1>
<p>{{ status == 404 ? "There's no such page here." : "Sorry, that didn't work." }} <a href="/">See the latest posts</a></p>
{% endblock %}
