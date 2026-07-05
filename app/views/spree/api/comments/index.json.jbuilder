# frozen_string_literal: true

json.comments(@comments) do |comment|
  json.partial! "spree/api/comments/comment", comment: comment
end
json.partial! "spree/api/shared/pagination", pagination: @comments
