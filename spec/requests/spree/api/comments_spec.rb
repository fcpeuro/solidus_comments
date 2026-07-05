# frozen_string_literal: true

require 'spec_helper'

module Spree::Api
  describe 'Comments', type: :request do
    let!(:order) { create(:order) }
    let!(:user) { create(:user) }
    let!(:comment) do
      Spree::Comment.create!(comment: 'First comment', commentable: order, user: user)
    end

    let(:attributes) do
      %w[id title comment commentable_id commentable_type comment_type_id user_id created_at updated_at]
    end

    before { stub_authentication! }

    context 'as an admin user' do
      let(:current_api_user) { create(:admin_user) }

      describe 'GET /api/comments' do
        let!(:other_order) { create(:order) }
        let!(:other_comment) do
          Spree::Comment.create!(comment: 'Second comment', commentable: other_order, user: user)
        end

        it 'lists all comments' do
          get spree.api_comments_path

          expect(response).to have_http_status(:ok)
          expect(json_response['comments'].count).to eq(2)
          expect(json_response['comments'].first.keys).to match_array(attributes)
        end

        it 'can be paginated' do
          get spree.api_comments_path, params: { per_page: 1 }

          expect(json_response['comments'].count).to eq(1)
          expect(json_response['current_page']).to eq(1)
          expect(json_response['pages']).to eq(2)
        end

        it 'can be filtered by commentable' do
          get spree.api_comments_path, params: {
            commentable_type: 'Spree::Order',
            commentable_id: order.id
          }

          expect(json_response['comments'].count).to eq(1)
          expect(json_response['comments'].first['id']).to eq(comment.id)
        end

        it 'can be filtered by ids' do
          get spree.api_comments_path, params: { ids: other_comment.id.to_s }

          expect(json_response['comments'].count).to eq(1)
          expect(json_response['comments'].first['id']).to eq(other_comment.id)
        end
      end

      describe 'GET /api/comments/:id' do
        it 'returns a single comment' do
          get spree.api_comment_path(comment.id)

          expect(response).to have_http_status(:ok)
          expect(json_response['id']).to eq(comment.id)
          expect(json_response['comment']).to eq('First comment')
        end

        it 'returns a 404 for a missing comment' do
          get spree.api_comment_path(0)

          expect(response).to have_http_status(:not_found)
        end
      end

      describe 'POST /api/comments' do
        let(:params) do
          {
            comment: {
              comment: 'A brand new comment',
              commentable_type: 'Spree::Order',
              commentable_id: order.id,
              user_id: user.id
            }
          }
        end

        it 'creates a comment' do
          expect {
            post spree.api_comments_path, params: params
          }.to change(Spree::Comment, :count).by(1)

          expect(response).to have_http_status(:created)
          expect(json_response['comment']).to eq('A brand new comment')
          expect(json_response['commentable_id']).to eq(order.id)
        end

        it 'defaults the author to the current api user when not provided' do
          post spree.api_comments_path, params: {
            comment: {
              comment: 'Authored by current user',
              commentable_type: 'Spree::Order',
              commentable_id: order.id
            }
          }

          expect(response).to have_http_status(:created)
          expect(Spree::Comment.last.user_id).to eq(current_api_user.id)
        end

        it 'returns errors for an invalid comment' do
          post spree.api_comments_path, params: {
            comment: {
              comment: '',
              commentable_type: 'Spree::Order',
              commentable_id: order.id,
              user_id: user.id
            }
          }

          expect(response).to have_http_status(:unprocessable_entity)
          expect(json_response['errors']).to have_key('comment')
        end
      end

      describe 'PUT /api/comments/:id' do
        it 'updates a comment' do
          put spree.api_comment_path(comment.id), params: {
            comment: { comment: 'An edited comment' }
          }

          expect(response).to have_http_status(:ok)
          expect(json_response['comment']).to eq('An edited comment')
          expect(comment.reload.comment).to eq('An edited comment')
        end

        it 'returns errors for an invalid update' do
          put spree.api_comment_path(comment.id), params: {
            comment: { comment: '' }
          }

          expect(response).to have_http_status(:unprocessable_entity)
          expect(json_response['errors']).to have_key('comment')
        end
      end
    end

    context 'as a non-admin user' do
      let(:current_api_user) { create(:user) }

      it 'is not authorized to create a comment' do
        post spree.api_comments_path, params: {
          comment: {
            comment: 'Nope',
            commentable_type: 'Spree::Order',
            commentable_id: order.id,
            user_id: user.id
          }
        }

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
