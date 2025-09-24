# frozen_string_literal: true

require 'rails_helper'

RSpec.describe 'Post Queries', type: :request do
  describe 'posts query' do
    let!(:user1) { User.create!(name: 'Author One', email: 'author1@example.com') }
    let!(:user2) { User.create!(name: 'Author Two', email: 'author2@example.com') }
    
    let!(:published_post1) do
      user1.posts.create!(
        title: 'First Published Post',
        content: 'This is the content of the first published post with enough text to meet validation requirements.',
        published: true,
        published_at: 3.days.ago
      )
    end
    
    let!(:published_post2) do
      user2.posts.create!(
        title: 'Second Published Post',
        content: 'This is another published post with interesting content that users will enjoy reading.',
        published: true,
        published_at: 1.day.ago
      )
    end
    
    let!(:draft_post) do
      user1.posts.create!(
        title: 'Draft Post Title',
        content: 'This is a draft post that has not been published yet but contains good content.',
        published: false
      )
    end

    context 'when getting all posts' do
      let(:query) do
        <<~GQL
          query GetPosts($publishedOnly: Boolean, $limit: Int, $orderBy: String) {
            posts(publishedOnly: $publishedOnly, limit: $limit, orderBy: $orderBy) {
              id
              title
              content
              published
              publishedAt
              user {
                id
                name
              }
            }
          }
        GQL
      end

      context 'with default parameters' do
        before do
          post '/graphql', params: { query: query }
        end

        it 'returns all posts including drafts' do
          expect(response).to have_http_status(:success)
          
          json_response = JSON.parse(response.body)
          expect(json_response['errors']).to be_nil
          
          posts_data = json_response.dig('data', 'posts')
          expect(posts_data).to be_an(Array)
          expect(posts_data.length).to eq(3)
          
          titles = posts_data.map { |p| p['title'] }
          expect(titles).to include('First Published Post', 'Second Published Post', 'Draft Post Title')
        end
      end

      context 'with published_only: true' do
        before do
          post '/graphql', params: { 
            query: query, 
            variables: { publishedOnly: true }.to_json
          }
        end

        it 'returns only published posts' do
          expect(response).to have_http_status(:success)
          
          json_response = JSON.parse(response.body)
          posts_data = json_response.dig('data', 'posts')
          
          expect(posts_data.length).to eq(2)
          
          titles = posts_data.map { |p| p['title'] }
          expect(titles).to include('First Published Post', 'Second Published Post')
          expect(titles).not_to include('Draft Post Title')
          
          posts_data.each do |post|
            expect(post['published']).to be true
            expect(post['publishedAt']).not_to be_nil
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

        it 'returns limited number of posts' do
          expect(response).to have_http_status(:success)
          
          json_response = JSON.parse(response.body)
          posts_data = json_response.dig('data', 'posts')
          
          expect(posts_data.length).to eq(2)
        end
      end

      context 'with order_by: published_at' do
        before do
          post '/graphql', params: { 
            query: query, 
            variables: { orderBy: 'published_at', publishedOnly: true }.to_json
          }
        end

        it 'returns posts ordered by publication date' do
          expect(response).to have_http_status(:success)
          
          json_response = JSON.parse(response.body)
          posts_data = json_response.dig('data', 'posts')
          
          expect(posts_data.length).to eq(2)
          # Should be ordered by published_at (most recent first)
          expect(posts_data.first['title']).to eq('Second Published Post')
          expect(posts_data.last['title']).to eq('First Published Post')
        end
      end
    end
  end

  describe 'post query' do
    let!(:user) { User.create!(name: 'Post Author', email: 'author@example.com') }
    let!(:test_post) do
      user.posts.create!(
        title: 'Test Post Title',
        content: 'This is the content of the test post with enough text to meet validation requirements.',
        published: true,
        published_at: 1.day.ago
      )
    end

    let(:query) do
        <<~GQL
        query GetPost($id: ID!) {
          post(id: $id) {
            id
            title
            content
            published
            publishedAt
            readingTime
            excerpt(length: 50)
            user {
              id
              name
              email
            }
            comments {
              id
              content
            }
          }
        }
      GQL
    end

    context 'when post exists' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { id: test_post.id.to_s }.to_json
        }
      end

      it 'returns the requested post with all fields' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        post_data = json_response.dig('data', 'post')
        expect(post_data).not_to be_nil
        expect(post_data['id']).to eq(test_post.id.to_s)
        expect(post_data['title']).to eq('Test Post Title')
        expect(post_data['published']).to be true
        expect(post_data['readingTime']).to be_a(Integer)
        expect(post_data['excerpt']).to be_a(String)
        expect(post_data['excerpt'].length).to be <= 50
      end

      it 'includes user information' do
        json_response = JSON.parse(response.body)
        post_data = json_response.dig('data', 'post')
        
        user_data = post_data['user']
        expect(user_data).not_to be_nil
        expect(user_data['name']).to eq('Post Author')
        expect(user_data['email']).to eq('author@example.com')
      end

      it 'includes comments array' do
        json_response = JSON.parse(response.body)
        post_data = json_response.dig('data', 'post')
        
        expect(post_data['comments']).to be_an(Array)
      end
    end

    context 'when post does not exist' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { id: '999999' }.to_json
        }
      end

      it 'returns null for non-existent post' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        post_data = json_response.dig('data', 'post')
        expect(post_data).to be_nil
      end
    end
  end

  describe 'popular_posts query' do
    let!(:user) { User.create!(name: 'Popular Author', email: 'popular@example.com') }
    
    let!(:first_post) do
      user.posts.create!(
        title: 'First Popular Post',
        content: 'This is the first published post.',
        published: true,
        published_at: 3.days.ago
      )
    end
    
    let!(:second_post) do
      user.posts.create!(
        title: 'Second Popular Post',
        content: 'This is the second published post.',
        published: true,
        published_at: 2.days.ago
      )
    end
    
    let!(:third_post) do
      user.posts.create!(
        title: 'Third Popular Post',
        content: 'This is the third published post.',
        published: true,
        published_at: 1.day.ago
      )
    end

    let(:query) do
      <<~GQL
        query GetPopularPosts($limit: Int) {
          popularPosts(limit: $limit) {
            id
            title
            published
            publishedAt
          }
        }
      GQL
    end

    context 'with default limit' do
      before do
        post '/graphql', params: { query: query }
      end

      it 'returns published posts' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        posts_data = json_response.dig('data', 'popularPosts')
        expect(posts_data).to be_an(Array)
        expect(posts_data.length).to eq(3)
        
        # All should be published
        posts_data.each do |post|
          expect(post['published']).to be true
          expect(post['publishedAt']).not_to be_nil
        end
        
        titles = posts_data.map { |p| p['title'] }
        expect(titles).to include('First Popular Post', 'Second Popular Post', 'Third Popular Post')
      end
    end

    context 'with custom limit' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { limit: 2 }.to_json
        }
      end

      it 'returns limited number of posts' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        posts_data = json_response.dig('data', 'popularPosts')
        
        expect(posts_data.length).to eq(2)
        
        # All should be published
        posts_data.each do |post|
          expect(post['published']).to be true
        end
      end
    end
  end

  describe 'recent_posts query' do
    let!(:user) { User.create!(name: 'Recent Author', email: 'recent@example.com') }
    
    let!(:newest_post) do
      user.posts.create!(
        title: 'Newest Post',
        content: 'This is the most recently created post.',
        published: true,
        published_at: 1.hour.ago,
        created_at: 1.hour.ago
      )
    end
    
    let!(:older_post) do
      user.posts.create!(
        title: 'Older Post',
        content: 'This is an older post that was created earlier.',
        published: true,
        published_at: 2.days.ago,
        created_at: 2.days.ago
      )
    end
    
    let!(:draft_recent_post) do
      user.posts.create!(
        title: 'Recent Draft',
        content: 'This is a recent draft post that is not published.',
        published: false,
        created_at: 30.minutes.ago
      )
    end

    let(:query) do
      <<~GQL
        query GetRecentPosts($limit: Int, $publishedOnly: Boolean) {
          recentPosts(limit: $limit, publishedOnly: $publishedOnly) {
            id
            title
            published
            createdAt
          }
        }
      GQL
    end

    context 'with default parameters (published only)' do
      before do
        post '/graphql', params: { query: query }
      end

      it 'returns recent published posts' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        expect(json_response['errors']).to be_nil
        
        posts_data = json_response.dig('data', 'recentPosts')
        expect(posts_data).to be_an(Array)
        expect(posts_data.length).to eq(2)
        
        # Should be ordered by created_at descending
        titles = posts_data.map { |p| p['title'] }
        expect(titles.first).to eq('Newest Post')
        expect(titles.last).to eq('Older Post')
        
        # All should be published
        posts_data.each do |post|
          expect(post['published']).to be true
        end
      end
    end

    context 'with published_only: false' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { publishedOnly: false }.to_json
        }
      end

      it 'returns all recent posts including drafts' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        posts_data = json_response.dig('data', 'recentPosts')
        
        expect(posts_data.length).to eq(3)
        
        titles = posts_data.map { |p| p['title'] }
        expect(titles).to include('Newest Post', 'Older Post', 'Recent Draft')
      end
    end

    context 'with custom limit' do
      before do
        post '/graphql', params: { 
          query: query, 
          variables: { limit: 1 }.to_json
        }
      end

      it 'returns limited number of recent posts' do
        expect(response).to have_http_status(:success)
        
        json_response = JSON.parse(response.body)
        posts_data = json_response.dig('data', 'recentPosts')
        
        expect(posts_data.length).to eq(1)
        expect(posts_data.first['title']).to eq('Newest Post')
      end
    end
  end
end
