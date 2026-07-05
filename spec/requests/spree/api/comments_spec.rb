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

      describe 'nested under a commentable' do
        let!(:other_order) { create(:order) }
        let!(:other_comment) do
          Spree::Comment.create!(comment: 'Other order comment', commentable: other_order, user: user)
        end

        describe 'GET /api/orders/:order_id/comments' do
          it "lists only that order's comments" do
            get spree.api_order_comments_path(order)

            expect(response).to have_http_status(:ok)
            expect(json_response['comments'].count).to eq(1)
            expect(json_response['comments'].first['id']).to eq(comment.id)
          end

          it 'returns a 404 for an unknown order' do
            get spree.api_order_comments_path('NOT-A-REAL-NUMBER')

            expect(response).to have_http_status(:not_found)
          end
        end

        describe 'GET /api/orders/:order_id/comments/:id' do
          it 'returns a comment within the order context' do
            get spree.api_order_comment_path(order, comment)

            expect(response).to have_http_status(:ok)
            expect(json_response['id']).to eq(comment.id)
          end

          it 'returns a 404 for a comment belonging to another order' do
            get spree.api_order_comment_path(order, other_comment)

            expect(response).to have_http_status(:not_found)
          end
        end

        describe 'POST /api/orders/:order_id/comments' do
          it 'attaches the comment to the order from the URL' do
            expect {
              post spree.api_order_comments_path(order), params: {
                comment: { comment: 'Scoped create' }
              }
            }.to change { order.comments.count }.by(1)

            expect(response).to have_http_status(:created)
            expect(json_response['commentable_type']).to eq('Spree::Order')
            expect(json_response['commentable_id']).to eq(order.id)
          end

          it 'ignores a conflicting commentable in the body (the URL wins)' do
            post spree.api_order_comments_path(order), params: {
              comment: {
                comment: 'URL wins',
                commentable_type: 'Spree::Order',
                commentable_id: other_order.id
              }
            }

            expect(response).to have_http_status(:created)
            expect(json_response['commentable_id']).to eq(order.id)
          end
        end

        describe 'PUT /api/orders/:order_id/comments/:id' do
          it 'updates a comment in context' do
            put spree.api_order_comment_path(order, comment), params: {
              comment: { comment: 'Edited in context' }
            }

            expect(response).to have_http_status(:ok)
            expect(comment.reload.comment).to eq('Edited in context')
          end

          it 'returns a 404 when the comment is not in the order' do
            put spree.api_order_comment_path(order, other_comment), params: {
              comment: { comment: 'nope' }
            }

            expect(response).to have_http_status(:not_found)
          end
        end

        describe 'DELETE /api/orders/:order_id/comments/:id' do
          it 'deletes the comment' do
            expect {
              delete spree.api_order_comment_path(order, comment)
            }.to change(Spree::Comment, :count).by(-1)

            expect(response).to have_http_status(:no_content)
          end

          it 'returns a 404 (deleting nothing) for a comment in another order' do
            expect {
              delete spree.api_order_comment_path(order, other_comment)
            }.not_to change(Spree::Comment, :count)

            expect(response).to have_http_status(:not_found)
          end
        end

        describe 'shipments as another commentable' do
          let!(:shipment) { create(:shipment) }
          let!(:shipment_comment) do
            Spree::Comment.create!(comment: 'Shipment note', commentable: shipment, user: user)
          end

          it "lists a shipment's comments" do
            get spree.api_shipment_comments_path(shipment)

            expect(response).to have_http_status(:ok)
            expect(json_response['comments'].count).to eq(1)
            expect(json_response['comments'].first['id']).to eq(shipment_comment.id)
          end

          it 'creates a comment on the shipment' do
            expect {
              post spree.api_shipment_comments_path(shipment), params: {
                comment: { comment: 'New shipment note' }
              }
            }.to change { shipment.comments.count }.by(1)

            expect(response).to have_http_status(:created)
            expect(json_response['commentable_type']).to eq('Spree::Shipment')
          end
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

      it 'is not authorized to create a comment nested under an order' do
        post spree.api_order_comments_path(order), params: {
          comment: { comment: 'Nope' }
        }

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
