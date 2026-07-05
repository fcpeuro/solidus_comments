# frozen_string_literal: true

module Spree
  module Api
    class CommentsController < Spree::Api::BaseController
      before_action :find_comment, only: [:show, :update]

      def index
        @comments = Spree::Comment.accessible_by(current_ability)
        @comments = @comments.where(commentable_type: params[:commentable_type]) if params[:commentable_type].present?
        @comments = @comments.where(commentable_id: params[:commentable_id]) if params[:commentable_id].present?
        @comments = @comments.where(id: params[:ids].to_s.split(",")) if params[:ids].present?
        @comments = paginate(@comments)
        respond_with(@comments)
      end

      def show
        respond_with(@comment)
      end

      def create
        authorize! :create, Spree::Comment
        @comment = Spree::Comment.new(comment_params)
        @comment.user ||= current_api_user

        if @comment.save
          respond_with(@comment, status: 201, default_template: :show)
        else
          invalid_resource!(@comment)
        end
      end

      def update
        authorize! :update, @comment

        if @comment.update(comment_params)
          respond_with(@comment, status: 200, default_template: :show)
        else
          invalid_resource!(@comment)
        end
      end

      private

      def find_comment
        @comment = Spree::Comment.accessible_by(current_ability, :show).find(params[:id])
      end

      def comment_params
        params.require(:comment).permit(permitted_comment_attributes)
      end

      def permitted_comment_attributes
        [:title, :comment, :comment_type_id, :commentable_id, :commentable_type, :user_id]
      end
    end
  end
end
