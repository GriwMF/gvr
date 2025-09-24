# frozen_string_literal: true

module Types
  class UserType < Types::BaseObject
    # Basic fields
    field :id, ID, null: false
    field :name, String, null: false
    field :email, String, null: false
    field :bio, String
    field :avatar_url, String
    field :created_at, GraphQL::Types::ISO8601DateTime, null: false
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: false
    
    # Computed fields
    field :display_name, String, null: false
    field :posts_count, Integer, null: false
    field :published_posts_count, Integer, null: false
    field :comments_count, Integer, null: false
    
    # Association fields
    field :posts, [Types::PostType], null: false
    field :published_posts, [Types::PostType], null: false
    field :comments, [Types::CommentType], null: false
    field :recent_posts, [Types::PostType], null: false do
      argument :limit, Integer, required: false, default_value: 5
    end
    
    # Resolvers for computed fields
    def display_name
      object.display_name
    end
    
    def posts_count
      # Use counter cache or efficient counting
      object.posts.count
    end
    
    def published_posts_count
      object.published_posts.count
    end
    
    def comments_count
      object.comments.count
    end
    
    # Resolvers for associations with performance optimization
    def posts
      # Use includes to avoid N+1 queries
      object.posts.includes(:user, :comments)
    end
    
    def published_posts
      object.published_posts.includes(:user, :comments)
    end
    
    def comments
      object.comments.includes(:user, :post)
    end
    
    def recent_posts(limit:)
      object.recent_posts(limit)
    end
  end
end
