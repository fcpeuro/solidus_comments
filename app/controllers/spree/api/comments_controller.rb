# frozen_string_literal: true

module Spree
  module Api
    class CommentsController < Spree::Api::BaseController
      # Commentable parents this controller can be nested under, mapped to how the
      # Spree API identifies them in the URL (orders and shipments are found by
      # number, matching the rest of the API). Add an entry here to expose the
      # nested `/api/<parent>/:<parent>_id/comments` routes for another
      # acts_as_commentable model.
      COMMENTABLE_PARENTS = {
        order_id: ->(identifier) { Spree::Order.find_by!(number: identifier) },
        shipment_id: ->(identifier) { Spree::Shipment.find_by!(number: identifier) }
      }.freeze

      before_action :load_commentable
      before_action :find_comment, only: [:show, :update, :destroy]

      def index
        @comments = comment_scope.accessible_by(current_ability)

        # Flat /api/comments supports filtering by an arbitrary commentable;
        # the nested route is already scoped to its parent, so skip these there.
        unless @commentable
          @comments = @comments.where(commentable_type: params[:commentable_type]) if params[:commentable_type].present?
          @comments = @comments.where(commentable_id: params[:commentable_id]) if params[:commentable_id].present?
        end
        @comments = @comments.where(id: params[:ids].to_s.split(",")) if params[:ids].present?

        @comments = paginate(@comments)
        respond_with(@comments)
      end

      def show
        respond_with(@comment)
      end

      def create
        authorize! :create, Spree::Comment
        @comment = comment_scope.new(comment_params)
        # When nested, the URL is the source of truth for the commentable.
        @comment.commentable = @commentable if @commentable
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

      def destroy
        authorize! :destroy, @comment
        @comment.destroy
        respond_with(@comment, status: 204)
      end

      private

      # Resolves the parent commentable when this controller is reached through a
      # nested route (e.g. /api/orders/:order_id/comments). Stays nil for the
      # flat /api/comments routes. A missing parent 404s via BaseController.
      def load_commentable
        COMMENTABLE_PARENTS.each do |param, finder|
          identifier = params[param]
          next if identifier.blank?

          @commentable = finder.call(identifier)
          break
        end
      end

      # Scope everything through the parent's comments when nested, so records
      # belonging to a different commentable 404 instead of leaking across context.
      def comment_scope
        @commentable ? @commentable.comments : Spree::Comment.all
      end

      def find_comment
        @comment = comment_scope.accessible_by(current_ability, :show).find(params[:id])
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
