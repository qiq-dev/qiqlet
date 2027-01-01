# qiqlet

A small web framework for [qiq](https://qiq-lang.com/), where the compiler checks your endpoints. Say what a JSON endpoint takes and returns, and qiqlet reads the request, rejects what doesn't fit, and writes the response.

```qiq
import Api, App, Context from "github.com/qiq-dev/qiqlet";

class NewUser {
    function __construct(public string name, public int age) {}
}

class User {
    function __construct(public int id, public string name, public int age) {}
}

App app = new App();
app->get("/", fn(Context c) => c->html("<h1>Hello</h1>"));

Api api = app->api("/api");
api->post("/users", function(NewUser input, Context c): User {
    c->status(201);
    return new User(1, input->name, input->age);
});

app->serve(":8080");
```

```sh
$ curl localhost:8080/api/users -H "Content-Type: application/json" -d '{"name": "Ada", "age": 36}'
{"id":1,"name":"Ada","age":36}
$ curl localhost:8080/api/users -H "Content-Type: application/json" -d '{"name": "Ada", "age": "x"}'
{"error":"age: expected int, found a string"}
$ curl localhost:8080/api/users -H "Content-Type: application/json" -d '{"name": "Ada"}'
{"error":"missing \"age\""}
```

`qiq build` turns an app into one program with the server inside, so there's nothing else to install where it runs.

## Start an app

In an empty folder:

```sh
qiq mod init example.com/app
qiq get github.com/qiq-dev/qiqlet
qiq run github.com/qiq-dev/qiqlet/cmd/qiqlet new
qiq run main.qiq    # then open http://127.0.0.1:8080
```

`new` writes a small guestbook to change into your own app: a page with a form, a database, a stylesheet, and tests. It never writes over a file. To start from nothing, or add qiqlet to a project you have, leave out that line.

It needs qiq 1.5 or later.

## Routes

`get`, `post`, `put`, `patch`, and `delete` add a route, and `handle` one for any other method, or with `""` for every method:

```qiq
app->get("/posts/{id}", fn(Context c) => c->html(render_post(posts->find(c->intParam("id")))));
app->get("/docs/{path...}", fn(Context c) => c->text(c->param("path")));
app->post("/posts", function(Context c): void {
    posts->add(c->form("title") ?? "", c->file("photo"));
    c->redirect("/posts");
});
app->files("/static", "public");    // the files in ./public
app->embedded("/assets", embed_files("assets"));    // files inside the program
```

- `{name}` matches one part of the path, and `{name...}` at the end matches the rest. The most specific route wins, whatever their order.
- A path that no route has gets a 404, and the wrong method a 405.

For pages, [wisp](https://github.com/qiq-dev/wisp) compiles templates into functions whose arguments are checked too.

## The context

Each handler gets a `Context`:

| | |
| --- | --- |
| `param(name)`, `intParam(name)` | A wildcard of the path. With `intParam`, anything but a whole number is a 404. |
| `query(name)`, `intQuery(name, fallback)` | A field of the query string. With `intQuery`, anything but a whole number is a 400. |
| `form(name)`, `file(name)`, `cookie(name)` | A form's field or file, or a cookie, or null |
| `text(s)`, `html(s)`, `json(value)`, `redirect(url)` | Write the response |
| `status(code)`, `header(name, value)` | Set its status or a header, as in `c->status(201)->json(user)` |
| `onFinish(action)` | Runs a function once the response is ready, even after an error |
| `request`, `response` | The standard library's `Request` and `ResponseWriter`, for the rest, such as `c->response->setCookie("theme", "dark")` |

## JSON APIs

The routes of an `Api` take and return values instead of writing responses:

```qiq
Api api = app->api("/api");

api->get("/users", fn(Context c) => users->all());
api->get("/users/{id}", function(Context c): ?User {
    return users->find(c->intParam("id"));    // null is a 404
});
api->put("/users/{id}", fn(NewUser input, Context c) => users->update(c->intParam("id"), input));
api->delete("/users/{id}", fn(Context c) => users->remove(c->intParam("id")));    // 204
```

- `post`, `put`, and `patch` read the body into the type of the function's first parameter. Every property must be there, unless it has a default or can be null. A body that doesn't fit is a 400 that says why, and your function isn't called.
- A method of an object can be a handler too, named without parentheses: `api->get("/users/{id}", users->show)`. That keeps related endpoints, and what they need, in one class.
- The request must say `Content-Type: application/json`, or it's a 415. That also keeps out forms on other sites, which can't send it.
- Errors are JSON, including a 404 for a path under `/api` that has no route: `{"error": "Not Found"}`.
- Only public properties are written, so keep what clients mustn't see, such as a password's hash, private or in another class.

## Validation

What the types can't say, such as a minimum length, goes in the class itself:

```qiq
import Errors, Validated from "github.com/qiq-dev/qiqlet/validation";

class NewUser implements Validated {
    function __construct(public string name, public int age, public ?string email = null) {}

    function validate(Errors errors): void {
        errors->required("name", this->name);
        errors->length("name", this->name, 2, 50);
        errors->range("age", this->age, 0, 150);
        errors->email("email", this->email);
        errors->check("name", this->name != "admin", "is taken");
    }
}
```

An `Api` validates such a body before it calls your function. If something is wrong, the reply is a 422 with the first thing wrong with each field:

```json
{"error": "name: is required", "fields": {"name": "is required", "age": "must be from 0 to 150"}}
```

| | |
| --- | --- |
| `required(field, value)` | There, and not blank |
| `length(field, value, min, max)` | From `min` to `max` characters |
| `range(field, value, min, max)`, `doubleRange(...)` | A number from `min` to `max` |
| `email(field, value)`, `url(field, value)` | Looks like an email address, or is an http or https URL |
| `matches(field, value, pattern, message)` | Matches a regular expression |
| `oneOf(field, value, allowed)` | One of an array of strings |
| `check(field, ok, message)` | A rule of your own |
| `nested(field, value)`, `items(field, values)` | The rules of a value inside this one, or of each in an array, with names such as `address.city` and `lines[2].amount` |

- Every rule but `required` lets null through, so a field that can be null is optional.
- A class inside another is only validated if the outer one says so, with `nested` or `items`.
- A body that's an array isn't validated by itself. In the handler: `Errors errors = new Errors(); errors->items("", lines); errors->throwIfAny();`

## Forms

A `Form` fills a class from a posted form, by the names of its public properties:

```qiq
import Form from "github.com/qiq-dev/qiqlet/forms";

app->get("/signup", fn(Context c) => c->html(signup_page(new Form<SignUp>())));

app->post("/signup", function(Context c): void {
    Form<SignUp> form = new Form<SignUp>();
    ?SignUp input = form->read(c);
    if (input == null) {
        c->status(422)->html(signup_page(form));
        return;
    }
    accounts->add(input);
    c->redirect("/welcome");
});
```

`read` returns null if a field doesn't fit its property, such as `abc` for an int, or if the class is `Validated` and breaks a rule. The page then shows the form again:

| | |
|---|---|
| `form->text("age")` | What was typed |
| `form->error("age")` | What's wrong with it, such as `must be a whole number`, or null |
| `form->checked("news")`, `form->checked("plan", "paid")` | Whether a checkbox is checked, or a radio button or option is the one chosen |

- Properties can be ints, doubles, bools, strings, and enums, or their `?` forms, which are null for an empty field. The compiler refuses a class with others. For files, and groups of checkboxes with one name, use the context.
- A field that isn't sent is its property's default, or false for a checkbox.
- The rules are checked once every field has the right type.
- To change something that exists, start with its text: `new Form<SignUp>({"name" => user->name})`.

## Groups and middleware

A group's routes share a path and middleware. Middleware gets the context and a function that carries on:

```qiq
app->use(function(Context c, function(): void next): void {
    c->header("X-Frame-Options", "DENY");
    next();
});

Group admin = app->group("/admin");
admin->use(function(Context c, function(): void next): void {
    if (c->cookie("admin") == null) {
        c->redirect("/login");
        return;    // stops here
    }
    next();
});
admin->get("/", fn(Context c) => c->html("<h1>Admin</h1>"));    // /admin
```

- The app's middleware runs for every request, even one without a route. A group's runs for its own routes, after that.
- Groups and APIs can have groups inside them, with `group`.
- Exceptions pass through the middleware, so it can catch one, or roll something back in a `finally`. The error response is written after that.

To pass something on, such as the user who's logged in, keep it in a `Local`. Handlers get it with its type, without a cast:

```qiq
Local<User> currentUser = new Local<User>();

api->use(function(Context c, function(): void next): void {
    currentUser->set(c, find_user(c) ?? throw new HttpError(401));
    next();
});
api->get("/me", fn(Context c) => currentUser->require(c));
```

`require` throws if nothing was set for the request, and `get` returns null.

## Sessions

A session is a class of your own, so a misspelled field or the wrong type doesn't compile:

```qiq
import CookieStore, Sessions from "github.com/qiq-dev/qiqlet/sessions";

class Visitor {
    public ?int userId = null;
    public string[] cart = [];
}

string secret = getenv("APP_SECRET") ?? throw new RuntimeException("set APP_SECRET");
Sessions<Visitor> sessions = new Sessions<Visitor>(new CookieStore(secret));

app->post("/cart/{item}", function(Context c): void {
    array_push(sessions->get(c)->cart, c->param("item"));    // saved with the response
    c->redirect("/cart");
});
```

| | |
| --- | --- |
| `get(c)` | The visitor's session, or a new one. Changes are saved once the request is handled. |
| `renew(c)` | Gives it a new cookie. **Call it when someone logs in**, so a cookie planted in their browser earlier is no use. |
| `end(c)` | Ends it, for logging out |
| `save(c)` | Saves it now, which only a handler that streams its response needs, before it starts |

- Public properties are kept, as JSON. Each needs a default, or to be one that can be null.
- A session that nothing changes isn't saved, and sets no cookie.
- It ends two weeks after the last visit, or `new Sessions<Visitor>(store, seconds: 3600)`.
- Behind a proxy with HTTPS, serve with `trustProxy: true`, and the cookie is only sent over HTTPS. `secure: true` does that whatever the request says.
- If two requests of one visitor change the session at the same time, the last one to finish wins.

There are two stores:

- `CookieStore(secret)` keeps the session in the cookie itself, encrypted. There's nothing to set up, and it works with any number of servers. It holds about 2,500 bytes, and someone with a copy of the cookie can use it until it expires, even after the visitor logs out. Make the secret with `openssl rand -hex 32`.
- `DatabaseStore(db)` keeps it in a table, `sessions`, which it creates. Sessions can be larger, and logging out ends them for good.

For anything else, implement `SessionStore`. With [redis](https://github.com/qiq-dev/redis), for example:

```qiq
class RedisStore implements SessionStore {
    function __construct(private Redis redis) {}

    function load(string cookie): ?string {
        return this->redis->get("session:" + cookie);
    }

    function save(?string cookie, string data, int expires): string {
        string id = cookie ?? bin2hex(random_bytes(32));
        // xx: a session that was ended meanwhile stays ended.
        this->redis->set("session:" + id, data, ex: expires - time(), nx: cookie == null, xx: cookie != null);
        return id;
    }

    function remove(string cookie): void {
        this->redis->del("session:" + cookie);
    }
}
```

## Forms on other sites

Without protection, a form on another site could post to yours as whoever is logged in (cross-site request forgery). One line stops that:

```qiq
app->use(csrf_protection());
```

Your forms need no hidden tokens. Browsers say where a request comes from, in the `Sec-Fetch-Site` and `Origin` headers, and one that would change something gets a 403 if that's another site, or another subdomain of yours. To allow one, give its origin: `csrf_protection(["https://admin.example.com"])`.

- Only `GET`, `HEAD`, and `OPTIONS` are let through without a check, so don't change anything in those.
- A request with neither header is let through, since it's from a program such as curl, or a browser from before 2020 or so.
- If a proxy is in front, it must pass on the `Host` header. nginx needs `proxy_set_header Host $host;`.

## Limiting attempts

Without a limit, someone can guess at passwords all day. A `Limiter` counts attempts by the client's address, and replies with a 429 after too many:

```qiq
import Limiter from "github.com/qiq-dev/qiqlet/limits";

Limiter logins = new Limiter(db, "login", 10, 900);    // 10 in 15 minutes

app->post("/login", function(Context c): void {
    logins->attempt(c);    // before checking the password
    log_in(c);
});
```

- The counts are in a database table, `limits`, which it creates, so every worker and server shares them.
- `attempt(c, key)` counts by a key of yours instead. Don't use only an account's name for logins, since anyone could then lock that account out.
- `api->use(limiter->middleware)` limits every request to a group or an API. Each one writes to the database.
- Behind a proxy, serve with `trustProxy: true`. Otherwise every client has the proxy's address, and they all share one count.

`c->clientAddress()` is the address on its own.

## Errors

Throw an `HttpError` to reply with an error, from a handler, middleware, or anything they call:

```qiq
throw new HttpError(403, "only the author can change a post");
```

Any other exception is a 500. It's logged with its stack trace, and the client only sees `Internal Server Error`, or with `new App(debug: true)` the exception's message too.

`onError` writes your own error pages, for everything but an `Api`:

```qiq
app->onError(fn(Context c, HttpError e) => c->html(render_error(e->status, e->getMessage())));
```

An error replaces what the handler wrote, but not headers and cookies it set.

## No container

Create what your app needs, and pass it on. If something is missing, the program doesn't compile:

```qiq
function shop_app(Database db, Mailer mailer): App {
    Orders orders = new Orders(db, mailer);
    App app = new App();
    app->api("/api")->get("/orders", fn(Context c) => orders->all());
    return app;
}
```

A test can then give it a database of its own.

## Tests

`TestClient` calls an app without a network or a port, and keeps its cookies as a browser does:

```qiq
import Test from "std/testing";
import TestClient from "github.com/qiq-dev/qiqlet/testing";

function test_adding_a_user(Test t): void {
    TestClient client = new TestClient(my_app(Database::open("sqlite::memory:")));
    User made = client->sendJson("POST", "/api/users", new NewUser("Ada", 36))->json();
    t->equal(made->name, "Ada");
    t->equal(client->get("/api/users/99")->status, 404);
}
```

`get(url)`, `delete(url)`, `post(url, fields)` for a form, and `request(method, url, body, headers)` for anything else return a `TestResponse`, with `status`, `text()`, `json()`, `header(name)`, and `cookies()`. Set `client->headers["Authorization"]` to send a header each time.

## Serving

```qiq
app->serve("127.0.0.1:8080", trustProxy: true, concurrency: 100);
```

- There's a process for each CPU, or `workers` of them, each handling `concurrency` requests at a time (one by default). More suits handlers that wait for a database or another service.
- Put nginx or Caddy in front for HTTPS, and set `trustProxy` so the client's address is right. [DEPLOY.md](DEPLOY.md) shows how to put an app on a server, step by step.
- `log: false` turns off the line written for each request.
- `app->handler()` is the app as a handler for `std/net/http/server`, for example to compress responses with `http_gzip`.

qiqlet adds about 5 microseconds of CPU time to each request, compared with the standard library's router on its own.

## Examples

- [examples/blog](examples/blog) is a whole site: posts with drafts, comments, pages of results, a feed, and an author who logs in to write. Its pages are [wisp](https://github.com/qiq-dev/wisp) templates.
- [examples/login](examples/login) has pages that need a login, with hashed passwords, a session, and protected forms.
- [examples/notes](examples/notes) is a small JSON API with tokens and a database.

All of them have tests. To run one:

```sh
qiq run examples/login/main.qiq
```

The blog keeps its data in `blog.db`, in the folder you start it from:

```sh
cd examples/blog
BLOG_PASSWORD="something long" qiq run main.qiq    # then log in at localhost:8080/login
```

Its stylesheet is inside the program, so `qiq build main.qiq -o blog` makes one file that you can copy to a server and run. [DEPLOY.md](DEPLOY.md) does that.

After changing one of its templates, run `wisp build templates` there.
