# frozen_string_literal: true

Spree::Core::Engine.routes.draw do
  namespace :admin do
    resources :comments, only: [:create, :update, :destroy]
    resources :comment_types

    resources :orders do
      member do
        get :comments
      end
    end
  end

  namespace :api, defaults: {format: "json"} do
    resources :comments, only: [:index, :show, :create, :update]

    # Comments nested under their commentable, scoped to that parent, e.g.
    # /api/orders/:order_id/comments. Parents are keyed by number (Spree API
    # convention); keep this list in sync with
    # Spree::Api::CommentsController::COMMENTABLE_PARENTS.
    resources :orders, only: [] do
      resources :comments, only: [:index, :show, :create, :update, :destroy]
    end

    resources :shipments, only: [] do
      resources :comments, only: [:index, :show, :create, :update, :destroy]
    end
  end
end
