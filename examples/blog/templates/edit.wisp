{# Writes a new post, or changes `post`. #}
{% params ?Post post, PostInput input, Errors errors, Visitor visitor %}
{% import Post, PostInput from "../posts" %}
{% import Errors from "github.com/qiq-dev/qiqlet/validation" %}
{% import Visitor from "../visitor" %}
{% extends "layout.wisp" with (post == null ? "New post" : "Edit post", visitor) %}

{% block content %}
<h1>{{ post == null ? "New post" : "Edit post" }}</h1>
<form class="fields" method="post">
<label>Title <input name="title" value="{{ input->title }}" maxlength="200" required></label>
{% include "field_error.wisp" with (errors, "title") %}
<label>Text <textarea name="body" rows="16" required>{{ input->body }}</textarea></label>
{% include "field_error.wisp" with (errors, "body") %}
<label class="check"><input name="publish" type="checkbox" value="yes"{{ input->publish ? " checked" : "" }}> Published</label>
<button>Save</button>
</form>
{% if post != null %}
<form method="post" action="/admin/posts/{{ post->id }}/delete"><button>Delete this post</button></form>
{% endif %}
{% endblock %}
