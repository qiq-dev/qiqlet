{% params Post post, Comment[] comments, Form<CommentInput> form, Visitor visitor, string notice %}
{% import Comment, CommentInput, Post from "../posts" %}
{% import Form from "github.com/qiq-dev/qiqlet/forms" %}
{% import Visitor from "../visitor" %}
{% extends "layout.wisp" with (post->title, visitor, notice) %}

{% block content %}
<article>
<h1>{{ post->title }}</h1>
<p class="about">{{ post->date() }}
{% if visitor->author %}
<a href="/admin/posts/{{ post->id }}">Edit</a>
{% endif %}
</p>
{% for paragraph in post->paragraphs() %}
<p>{{ paragraph | nl2br }}</p>
{% endfor %}
</article>
<section id="comments">
<h2>Comments</h2>
{% for comment in comments %}
<div class="comment">
<p class="about"><strong>{{ comment->name }}</strong>, {{ comment->date() }}</p>
<p>{{ comment->body | nl2br }}</p>
{% if visitor->author %}
<form method="post" action="/admin/posts/{{ post->id }}/comments/{{ comment->id }}/delete"><button>Delete comment</button></form>
{% endif %}
</div>
{% else %}
<p>No comments yet.</p>
{% endfor %}
<form class="fields" method="post" action="{{ post->url() }}/comments#comments">
<label>Name <input name="name" value="{{ form->text("name") }}" maxlength="50" required></label>
{% include "field_error.wisp" with (form->errors, "name") %}
<label>Comment <textarea name="body" rows="4" maxlength="2000" required>{{ form->text("body") }}</textarea></label>
{% include "field_error.wisp" with (form->errors, "body") %}
<button>Add comment</button>
</form>
</section>
{% endblock %}
