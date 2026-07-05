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
  end
end
