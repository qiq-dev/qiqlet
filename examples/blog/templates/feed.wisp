{% params Post[] posts, string site %}
{% import Post from "../posts" %}
<?xml version="1.0" encoding="UTF-8"?>
<rss version="2.0">
<channel>
<title>A small blog</title>
<link>{{ site }}/</link>
<description>The latest posts</description>
{% for post in posts %}
<item>
<title>{{ post->title }}</title>
<link>{{ site }}{{ post->url() }}</link>
<guid>{{ site }}{{ post->url() }}</guid>
<pubDate>{{ post->feedDate() }}</pubDate>
<description>{{ post->paragraphs()[0] }}</description>
</item>
{% endfor %}
</channel>
</rss>
