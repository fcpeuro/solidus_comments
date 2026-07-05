Solidus Comments
==============

[![CircleCI](https://circleci.com/gh/solidusio-contrib/solidus_comments.svg?style=svg)](https://circleci.com/gh/solidusio-contrib/solidus_comments)

Solidus Comments is an extension for Solidus to allow commenting on different models via the
admin ui and currently supports Orders & Shipments.

Solidus Comments also supports optional comment Types which can be defined per comment-able
object (i.e. Order, Shipment, etc) via the admin Configuration tab.

This is based on a fork / rename of jderrett/spree-order-comments, and subsequently spree/spree-comments

Notes:

* Comments are create-only.  You cannot edit or remove them from the Admin UI.

API
---

Solidus Comments exposes a JSON API built on top of the Solidus (Spree) API for
listing, viewing, creating, and updating comments. All endpoints live under the
`/api` namespace and require a valid Spree API key (passed via the `Authorization:
Bearer <token>` header or a `token` query parameter), just like the rest of the
Solidus API. Access is authorized through the standard Solidus abilities, so a
user must be able to manage `Spree::Comment` to create or update comments.

| Method | Path                | Description                     |
|--------|---------------------|---------------------------------|
| GET    | `/api/comments`     | List comments                   |
| GET    | `/api/comments/:id` | View a single comment           |
| POST   | `/api/comments`     | Create a comment                |
| PUT    | `/api/comments/:id` | Update a comment                |

### Listing

`GET /api/comments` returns a paginated collection. It accepts the following
optional filters:

* `commentable_type` / `commentable_id` — restrict to a single commentable (e.g.
  an order or shipment).
* `ids` — a comma-separated list of comment ids.
* `page` / `per_page` — pagination controls.

```shell
curl -H "Authorization: Bearer YOUR_API_KEY" \
  "https://your-store.example.com/api/comments?commentable_type=Spree::Order&commentable_id=1"
```

### Creating

```shell
curl -X POST \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"comment": {"comment": "Customer called about this order", "commentable_type": "Spree::Order", "commentable_id": 1, "comment_type_id": 2}}' \
  "https://your-store.example.com/api/comments"
```

The `user_id` (comment author) may be supplied explicitly; when omitted it
defaults to the authenticated API user.

### Updating

```shell
curl -X PUT \
  -H "Authorization: Bearer YOUR_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"comment": {"comment": "Updated note"}}' \
  "https://your-store.example.com/api/comments/1"
```

Installation
------------

Add the following to your Gemfile (or check Versionfile for Solidus versions requirements):

    gem "solidus_comments"

Run:

```shell
bundle install
bundle exec rails g solidus_comments:install
```

Run the migrations if you did not during the installation generator:

    bundle exec rake db:migrate

Start your server:

    rails s
