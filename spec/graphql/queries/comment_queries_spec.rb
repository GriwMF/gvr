# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Comment Queries', type: :request do
  describe 'comments query' do
    let!(:user1) { User.create!(name: 'Commenter One', email: 'commenter1@example.com') }
    let!(:user2) { User.create!(name: 'Commenter Two', email: 'commenter2@example.com') }
    
    let!(:post1) do
      user1.posts.create!(
        title: 'First Post with Comments',
        content: 'This is the first post that will have comments.',
        published: true,
        published_at: 2.days.ago
      )
    end
    
    let!(:post2) do
      user2.posts.create!(
        title: 'Second Post with Comments',
        content: 'This is the second post that will also have comments.',
        published: true,
        published_at: 1.day.ago
      )
    end
    
    let!(:comment1) do
      post1.comments.create!(
        user: user1,
        content: 'This is the first comment on the first post.'
      )
    end
    
    let!(:comment2) do
      post1.comments.create!(
        user: user2,
        content: 'This is the second comment on the first post.'
      )
    end
    
    let!(:comment3) do
      post2.comments.create!(
        user: user1,
        content: 'This is a comment on the second post.'
      )
    end

    context 'when getting all comments' do
      let(:query) do
        <<~GQL
          query GetComments($postId: ID, $userId: ID, $limit: Int) {
            comments(postId: $postId, userId: $userId, limit: $limit) {
              id
              content
              createdAt
              updatedAt
              user {
                id
                name
                email
              }
              post {
                id
                title
              }
            }
          }
        GQL
      end

      context 'with no filters' do
        before do
          post '/graphql', params: { query: query }
        end

        it 'returns all comments' do
          expect(response).to have_http_status(:success)
          
          json_response = JSON.parse(response.body)
          expect(json_response['errors']).to be_nil
          
          comments_data = json_response.dig('data', 'comments')
          expect(comments_data).to be_an(Array)
          expect(comments_data.length).to eq(3)
          
          contents = comments_data.map { |c| c['content'] }
          expect(contents).to include(
            'This is the first comment on the first post.',
            'This is the second comment on the first post.',
            'This is a comment on the second post.'
          )
        end

        it 'includes user and post information' do
          json_response = JSON.parse(response.body)
          comments_data = json_response.dig('data', 'comments')
          
          comment = comments_data.first
          expect(comment['user']).to include('id', 'name', 'email')
          expect(comment['post']).to include('id', 'title')
        end
      end

      context 'filtered by post_id' do
        before do
          post '/graphql', params: { 
            query: query, 
            variables: { postId: post1.id.to_s }.to_json
          }
        end

        it 'returns comments for specific post' do
          expect(response).to have_http_status(:success)
          
          json_response = JSON.parse(response.body)
          comments_data = json_response.dig('data', 'comments')
          
          expect(comments_data.length).to eq(2)
          
          contents = comments_data.map { |c| c['content'] }
          expect(contents).to include(
            'This is the first comment on the first post.',
            'This is the second comment on the first post.'
          )
          expect(contents).not_to include('This is a comment on the second post.')
          
          # All comments should be for the same post
          comments_data.each do |comment|
            expect(comment['post']['id']).to eq(post1.id.to_s)
          end
        end
      end

      context 'filtered by user_id' do
        before do
          post '/graphql', params: { 
            query: query, 
            variables: { userId: user1.id.to_s }.to_json
          }
        end

        it 'returns comments by specific user' do
          expect(response).to have_http_status(:success)
          
          json_response = JSON.parse(response.body)
          comments_data = json_response.dig('data', 'comments')
          
          expect(comments_data.length).to eq(2)
          
          contents = comments_data.map { |c| c['content'] }
          expect(contents).to include(
            'This is the first comment on the first post.',
            'This is a comment on the second post.'
          )
          expect(contents).not_to include('This is the second comment on the first post.')
          
          # All comments should be by the same user
          comments_data.each do |comment|
            expect(comment['user']['id']).to eq(user1.id.to_s)
          end
        end
      end

      context 'with limit parameter' do
        before do
          post '/graphql', params: { 
            query: query, 
            variables: { limit: 2 }.to_json
          }
        end

        it 'returns limited number of comments' do
          expect(response).to have_http_status(:success)
          
          json_response = JSON.parse(response.body)
          comments_data = json_response.dig('data', 'comments')
          
          expect(comments_data.length).to eq(2)
        end
      end

      context 'with multiple filters' do
        before do
          post '/graphql', params: { 
            query: query, 
            variables: { postId: post1.id.to_s, userId: user2.id.to_s }.to_json
          }
        end

        it 'returns comments matching all filters' do
          expect(response).to have_http_status(:success)
          
          json_response = JSON.parse(response.body)
          comments_data = json_response.dig('data', 'comments')
          
          expect(comments_data.length).to eq(1)
          expect(comments_data.first['content']).to eq('This is the second comment on the first post.')
          expect(comments_data.first['user']['id']).to eq(user2.id.to_s)
          expect(comments_data.first['post']['id']).to eq(post1.id.to_s)
        end
      end
    end
  end

  describe 'comment query' do
    let!(:user) { User.create!(name: 'Comment Author', email: 'author@example.com') }
    let!(:test_post) do
      user.posts.create!(
        title: 'Test Post for Comment',
        content: 'This post will have a test comment.',
        published: true,
        published_at: 1.day.ago
      )
    end
    
    let!(:test_comment) do
      test_post.comments.create!(
        user: user,
        content: 'This is a test comment with enough content to be meaningful.'
      )
    end

    let(:query) do
      <<~GQL
        query GetComment($id: ID!) {
          comment(id: $id) {
            id
            content
            createdAt
            updatedAt
            excerpt(length: 30)
            user {
              id
              name
              email
            }
            post {
              id
              title
              published
            }
          }
        }
      GQL
    end

    context 'when comment exists' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { id: test_comment.id.to_s }.to_json
        }
      end

      it 'returns the requested comment with all fields' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        comment_data = json_response.dig('data', 'comment')
        expect(comment_data).not_to be_nil
        expect(comment_data['id']).to eq(test_comment.id.to_s)
        expect(comment_data['content']).to eq('This is a test comment with enough content to be meaningful.')
        expect(comment_data['excerpt']).to be_a(String)
        expect(comment_data['excerpt'].length).to be <= 30
      end

      it 'includes user information' do
        json_response = JSON.parse(response.body)
        comment_data = json_response.dig('data', 'comment')
        
        user_data = comment_data['user']
        expect(user_data).not_to be_nil
        expect(user_data['name']).to eq('Comment Author')
        expect(user_data['email']).to eq('author@example.com')
      end

      it 'includes post information' do
        json_response = JSON.parse(response.body)
        comment_data = json_response.dig('data', 'comment')
        
        post_data = comment_data['post']
        expect(post_data).not_to be_nil
        expect(post_data['title']).to eq('Test Post for Comment')
        expect(post_data['published']).to be true
      end
    end

    context 'when comment does not exist' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { id: '999999' }.to_json
        }
      end

      it 'returns null for non-existent comment' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        comment_data = json_response.dig('data', 'comment')
        expect(comment_data).to be_nil
      end
    end
  end
end
