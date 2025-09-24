# frozen_string_literal: true

module Types
  class CommentType < Types::BaseObject
    # Basic fields
    field :id, ID, null: false
    field :content, String, null: false
    field :user_id, Integer, null: false
    field :post_id, Integer, null: false
    field :created_at, GraphQL::Types::ISO8601DateTime, null: false
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: false
    
    # Computed fields
    field :excerpt, String, null: false do
      argument :length, Integer, required: false, default_value: 100
    end
    
    # Association fields
    field :user, Types::UserType, null: false
    field :post, Types::PostType, null: false
    
    # Resolvers for computed fields
    def excerpt(length:)
      object.excerpt(length)
    end
 
    def user
      # This should be preloaded to avoid N+1
      object.user
    end
    
    def post
      # This should be preloaded to avoid N+1
      object.post
    end
  end
end
