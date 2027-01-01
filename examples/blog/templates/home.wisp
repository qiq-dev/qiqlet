{% params Post[] posts, int page, int pages, Visitor visitor, string notice %}
{% import Post from "../posts" %}
{% import Visitor from "../visitor" %}
{% extends "layout.wisp" with ("A small blog", visitor, notice) %}

{% block content %}
{% for post in posts %}
<article>
<h2><a href="{{ post->url() }}">{{ post->title }}</a></h2>
<p class="about">{{ post->date() }}, {{ post->comments }} {{ post->comments == 1 ? "comment" : "comments" }}</p>
<p>{{ post->paragraphs()[0] }}</p>
</article>
{% else %}
<p>No posts yet.</p>
{% endfor %}
{% if pages > 1 %}
<nav class="pages">
{% if page > 1 %}
<a href="/?page={{ page - 1 }}" rel="prev">Newer</a>
{% endif %}
<span>Page {{ page }} of {{ pages }}</span>
{% if page < pages %}
<a href="/?page={{ page + 1 }}" rel="next">Older</a>
{% endif %}
</nav>
{% endif %}
{% endblock %}
