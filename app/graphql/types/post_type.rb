# frozen_string_literal: true

module Types
  class PostType < Types::BaseObject
    # Basic fields
    field :id, ID, null: false
    field :title, String, null: false
    field :content, String, null: false
    field :user_id, Integer, null: false
    field :published, Boolean, null: false
    field :published_at, GraphQL::Types::ISO8601DateTime
    field :created_at, GraphQL::Types::ISO8601DateTime, null: false
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: false
    
    # Computed fields
    field :excerpt, String, null: false do
      argument :length, Integer, required: false, default_value: 150
    end
    field :reading_time, Integer, null: false
    field :comments_count, Integer, null: false
    field :published_recently, Boolean, null: false do
      argument :days, Integer, required: false, default_value: 7
    end
    
    # Association fields
    field :user, Types::UserType, null: false
    field :comments, [Types::CommentType], null: false
    
    # Resolvers for computed fields
    def excerpt(length:)
      object.excerpt(length)
    end
    
    def reading_time
      object.reading_time
    end
    
    def comments_count
      object.comments_count
    end
    
    
    def published_recently(days:)
      object.published_recently?(days)
    end
    
    # Resolvers for associations with performance optimization
    def user
      # This should be preloaded to avoid N+1
      object.user
    end
    
    def comments
      # Load comments with their associations
      object.comments.includes(:user)
    end
  end
end
