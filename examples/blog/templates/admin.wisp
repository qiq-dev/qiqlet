{% params Post[] posts, Visitor visitor, string notice %}
{% import Post from "../posts" %}
{% import Visitor from "../visitor" %}
{% extends "layout.wisp" with ("Posts", visitor, notice) %}

{% block content %}
<h1>Posts</h1>
<ul class="posts">
{% for post in posts %}
<li><a href="/admin/posts/{{ post->id }}">{{ post->title }}</a> <span class="about">{{ post->date() }}</span></li>
{% else %}
<li>No posts yet. <a href="/admin/new">Write one</a></li>
{% endfor %}
</ul>
{% endblock %}
