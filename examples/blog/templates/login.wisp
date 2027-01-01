{% params string message, Visitor visitor %}
{% import Visitor from "../visitor" %}
{% extends "layout.wisp" with ("Log in", visitor, message) %}

{% block content %}
<h1>Log in</h1>
<form class="fields" method="post" action="/login">
<label>Password <input name="password" type="password" autocomplete="current-password" required autofocus></label>
<button>Log in</button>
</form>
{% endblock %}
