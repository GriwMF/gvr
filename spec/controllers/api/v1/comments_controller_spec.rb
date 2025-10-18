# frozen_string_literal: true

require 'rails_helper'

RSpec.describe Api::V1::CommentsController, type: :controller do
  let!(:user) { User.create!(name: 'John Doe', email: 'john@example.com', bio: 'Test bio') }
  let!(:other_user) { User.create!(name: 'Jane Smith', email: 'jane@example.com') }
  
  let!(:published_post) do
    user.posts.create!(
      title: 'Published Post Title',
      content: 'This is a published post with enough content to meet validation requirements',
      published: true,
      published_at: 2.days.ago
    )
  end
  
  let!(:draft_post) do
    other_user.posts.create!(
      title: 'Draft Post Title',
      content: 'This is a draft post with enough content to meet validation requirements',
      published: false
    )
  end
  
  let!(:comment1) do
    published_post.comments.create!(
      content: 'This is the first comment on the published post',
      user: user
    )
  end
  
  let!(:comment2) do
    published_post.comments.create!(
      content: 'This is the second comment on the published post',
      user: other_user
    )
  end
  
  let!(:comment3) do
    draft_post.comments.create!(
      content: 'This is a comment on the draft post',
      user: user
    )
  end

  describe 'GET #index' do
    it 'returns all comments with success response' do
      get :index
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['success']).to be true
      expect(json_response['data']).to be_an(Array)
      expect(json_response['data'].length).to eq(3)
      
      comment_contents = json_response['data'].map { |c| c['content'] }
      expect(comment_contents).to include(
        'This is the first comment on the published post',
        'This is the second comment on the published post',
        'This is a comment on the draft post'
      )
    end

    it 'includes user and post information in each comment' do
      get :index
      
      json_response = JSON.parse(response.body)
      comment_data = json_response['data'].first
      
      expect(comment_data).to have_key('user')
      expect(comment_data).to have_key('post')
      expect(comment_data['user']).to have_key('id')
      expect(comment_data['user']).to have_key('name')
      expect(comment_data['user']).to have_key('email')
      expect(comment_data['user']).to have_key('display_name')
      expect(comment_data['post']).to have_key('id')
      expect(comment_data['post']).to have_key('title')
      expect(comment_data['post']).to have_key('published')
    end

    it 'filters comments by post_id when provided' do
      get :index, params: { post_id: published_post.id }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(2)
      post_ids = json_response['data'].map { |c| c['post_id'] }
      expect(post_ids).to all(eq(published_post.id))
    end

    it 'filters comments by user_id when provided' do
      get :index, params: { user_id: user.id }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(2)
      user_ids = json_response['data'].map { |c| c['user_id'] }
      expect(user_ids).to all(eq(user.id))
    end

    it 'orders comments by created_at ascending when order_by=created_at_asc' do
      get :index, params: { order_by: 'created_at_asc' }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(3)
      # Should be ordered by created_at asc (oldest first)
      expect(json_response['data'].first['content']).to eq('This is the first comment on the published post')
    end

    it 'orders comments by recent (created_at desc) by default' do
      get :index
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      # Should be ordered by created_at desc (most recent first)
      expect(json_response['data'].first['content']).to eq('This is a comment on the draft post')
    end

    it 'limits comments when limit parameter is provided' do
      get :index, params: { limit: 2 }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(2)
    end

    it 'combines filters correctly' do
      get :index, params: { post_id: published_post.id, user_id: user.id, limit: 1 }
      
      expect(response).to have_http_status(:ok)
      json_response = JSON.parse(response.body)
      
      expect(json_response['data'].length).to eq(1)
      expect(json_response['data'].first['post_id']).to eq(published_post.id)
      expect(json_response['data'].first['user_id']).to eq(user.id)
    end

    it 'includes excerpt in comment serialization' do
      get :index
      
      json_response = JSON.parse(response.body)
      comment_data = json_response['data'].first
      
      expect(comment_data).to have_key('excerpt')
      expect(comment_data['excerpt']).to be_a(String)
    end
  end

  describe 'GET #show' do
    context 'when comment exists' do
      it 'returns the comment with detailed information' do
        get :show, params: { id: comment1.id }
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['id']).to eq(comment1.id)
        expect(json_response['data']['content']).to eq('This is the first comment on the published post')
        expect(json_response['data']['user_id']).to eq(user.id)
        expect(json_response['data']['post_id']).to eq(published_post.id)
      end

      it 'includes detailed user information' do
        get :show, params: { id: comment1.id }
        
        json_response = JSON.parse(response.body)
        user_data = json_response['data']['user']
        
        expect(user_data['id']).to eq(user.id)
        expect(user_data['name']).to eq('John Doe')
        expect(user_data['email']).to eq('john@example.com')
        expect(user_data['display_name']).to eq('John Doe')
      end

      it 'includes detailed post information with post author' do
        get :show, params: { id: comment1.id }
        
        json_response = JSON.parse(response.body)
        post_data = json_response['data']['post']
        
        expect(post_data['id']).to eq(published_post.id)
        expect(post_data['title']).to eq('Published Post Title')
        expect(post_data['content']).to eq('This is a published post with enough content to meet validation requirements')
        expect(post_data['published']).to be true
        expect(post_data['published_at']).to be_present
        expect(post_data['user']).to be_present
        expect(post_data['user']['id']).to eq(user.id)
        expect(post_data['user']['name']).to eq('John Doe')
      end
    end

    context 'when comment does not exist' do
      it 'returns not found error' do
        get :show, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Record not found')
      end
    end
  end

  describe 'POST #create' do
    context 'with valid parameters' do
      let(:valid_params) do
        {
          comment: {
            content: 'This is a new comment with valid content',
            user_id: user.id,
            post_id: published_post.id
          }
        }
      end

      it 'creates a new comment and returns success response' do
        expect {
          post :create, params: valid_params
        }.to change(Comment, :count).by(1)
        
        expect(response).to have_http_status(:created)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['content']).to eq('This is a new comment with valid content')
        expect(json_response['data']['user_id']).to eq(user.id)
        expect(json_response['data']['post_id']).to eq(published_post.id)
      end

      it 'returns detailed comment information including post details' do
        post :create, params: valid_params
        
        json_response = JSON.parse(response.body)
        
        expect(json_response['data']['post']['content']).to be_present
        expect(json_response['data']['post']['user']).to be_present
        expect(json_response['data']['user']['display_name']).to be_present
      end
    end

    context 'with invalid parameters' do
      let(:invalid_params) do
        {
          comment: {
            content: '', # Empty content
            user_id: user.id,
            post_id: published_post.id
          }
        }
      end

      it 'does not create a comment and returns validation errors' do
        expect {
          post :create, params: invalid_params
        }.not_to change(Comment, :count)
        
        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Validation failed')
        expect(json_response['errors']).to be_an(Array)
        expect(json_response['errors']).to include(match(/Content can't be blank/))
      end

      it 'validates content length' do
        long_content = 'a' * 1001 # Exceeds max length
        post :create, params: {
          comment: {
            content: long_content,
            user_id: user.id,
            post_id: published_post.id
          }
        }
        
        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        
        expect(json_response['errors']).to include(match(/Content is too long/))
      end
    end

    context 'when user does not exist' do
      let(:nonexistent_user_params) do
        {
          comment: {
            content: 'This is a comment with valid content',
            user_id: 999999,
            post_id: published_post.id
          }
        }
      end

      it 'returns user not found error' do
        expect {
          post :create, params: nonexistent_user_params
        }.not_to change(Comment, :count)
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Validation failed')
        expect(json_response['errors']).to include('User not found')
      end
    end

    context 'when post does not exist' do
      let(:nonexistent_post_params) do
        {
          comment: {
            content: 'This is a comment with valid content',
            user_id: user.id,
            post_id: 999999
          }
        }
      end

      it 'returns post not found error' do
        expect {
          post :create, params: nonexistent_post_params
        }.not_to change(Comment, :count)
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Validation failed')
        expect(json_response['errors']).to include('Post not found')
      end
    end

    context 'when both user and post do not exist' do
      let(:both_nonexistent_params) do
        {
          comment: {
            content: 'This is a comment with valid content',
            user_id: 999999,
            post_id: 999998
          }
        }
      end

      it 'returns both user and post not found errors' do
        post :create, params: both_nonexistent_params
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['errors']).to include('User not found')
        expect(json_response['errors']).to include('Post not found')
      end
    end
  end

  describe 'PATCH #update' do
    context 'with valid parameters' do
      let(:update_params) do
        {
          id: comment1.id,
          comment: {
            content: 'This is updated comment content that meets validation requirements'
          }
        }
      end

      it 'updates the comment and returns success response' do
        patch :update, params: update_params
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['content']).to eq('This is updated comment content that meets validation requirements')
        
        comment1.reload
        expect(comment1.content).to eq('This is updated comment content that meets validation requirements')
      end

      it 'returns detailed comment information after update' do
        patch :update, params: update_params
        
        json_response = JSON.parse(response.body)
        
        expect(json_response['data']['post']['content']).to be_present
        expect(json_response['data']['post']['user']).to be_present
        expect(json_response['data']['user']['display_name']).to be_present
      end

      it 'ignores user_id and post_id in update params' do
        original_user_id = comment1.user_id
        original_post_id = comment1.post_id
        
        patch :update, params: {
          id: comment1.id,
          comment: {
            content: 'Updated content',
            user_id: other_user.id,
            post_id: draft_post.id
          }
        }
        
        expect(response).to have_http_status(:ok)
        comment1.reload
        expect(comment1.user_id).to eq(original_user_id)
        expect(comment1.post_id).to eq(original_post_id)
        expect(comment1.content).to eq('Updated content')
      end
    end

    context 'with invalid parameters' do
      let(:invalid_update_params) do
        {
          id: comment1.id,
          comment: {
            content: '' # Empty content
          }
        }
      end

      it 'does not update the comment and returns validation errors' do
        original_content = comment1.content
        patch :update, params: invalid_update_params
        
        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Validation failed')
        
        comment1.reload
        expect(comment1.content).to eq(original_content)
      end

      it 'validates content length on update' do
        long_content = 'a' * 1001 # Exceeds max length
        patch :update, params: {
          id: comment1.id,
          comment: { content: long_content }
        }
        
        expect(response).to have_http_status(:unprocessable_content)
        json_response = JSON.parse(response.body)
        
        expect(json_response['errors']).to include(match(/Content is too long/))
      end
    end

    context 'when comment does not exist' do
      it 'returns not found error' do
        patch :update, params: { id: 999999, comment: { content: 'New content' } }
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Record not found')
      end
    end
  end

  describe 'DELETE #destroy' do
    context 'when comment exists' do
      it 'deletes the comment and returns success message' do
        expect {
          delete :destroy, params: { id: comment1.id }
        }.to change(Comment, :count).by(-1)
        
        expect(response).to have_http_status(:ok)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be true
        expect(json_response['data']['message']).to eq('Comment deleted successfully')
      end
    end

    context 'when comment does not exist' do
      it 'returns not found error' do
        delete :destroy, params: { id: 999999 }
        
        expect(response).to have_http_status(:not_found)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to eq('Record not found')
      end
    end
  end

  describe 'parameter handling' do
    context 'when required comment parameter is missing in create' do
      it 'returns bad request error' do
        post :create, params: {}
        
        expect(response).to have_http_status(:bad_request)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to include('param is missing or the value is empty or invalid: comment')
      end
    end

    context 'when required comment parameter is missing in update' do
      it 'returns bad request error' do
        patch :update, params: { id: comment1.id }
        
        expect(response).to have_http_status(:bad_request)
        json_response = JSON.parse(response.body)
        
        expect(json_response['success']).to be false
        expect(json_response['message']).to include('param is missing or the value is empty or invalid: comment')
      end
    end
  end

  describe 'response format' do
    it 'always returns JSON format' do
      get :index
      expect(response.content_type).to include('application/json')
    end

    it 'includes success flag in all responses' do
      get :index
      json_response = JSON.parse(response.body)
      expect(json_response).to have_key('success')
    end

    it 'includes data in successful responses' do
      get :index
      json_response = JSON.parse(response.body)
      expect(json_response).to have_key('data')
    end

    it 'includes meta in response structure' do
      get :index
      json_response = JSON.parse(response.body)
      expect(json_response).to have_key('meta')
    end

    it 'includes computed fields in comment serialization' do
      get :show, params: { id: comment1.id }
      json_response = JSON.parse(response.body)
      comment_data = json_response['data']
      
      expect(comment_data).to have_key('excerpt')
      expect(comment_data['excerpt']).to be_a(String)
    end

    it 'serializes timestamps correctly' do
      get :show, params: { id: comment1.id }
      json_response = JSON.parse(response.body)
      comment_data = json_response['data']
      
      expect(comment_data).to have_key('created_at')
      expect(comment_data).to have_key('updated_at')
      expect(comment_data['created_at']).to be_present
      expect(comment_data['updated_at']).to be_present
    end
  end
end
