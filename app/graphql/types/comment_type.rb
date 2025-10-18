# frozen_string_literal: true

module Types
  class CommentType < Types::BaseObject
    field :id, ID, null: false
    field :content, String, null: false
    field :user_id, Integer, null: false
    field :post_id, Integer, null: false
    field :created_at, GraphQL::Types::ISO8601DateTime, null: false
    field :updated_at, GraphQL::Types::ISO8601DateTime, null: false
    
    field :excerpt, String, null: false do
      argument :length, Integer, required: false, default_value: 100
    end
    
    field :user, Types::UserType, null: false
    field :post, Types::PostType, null: false
    
    def excerpt(length:)
      object.excerpt(length)
    end
 
    def user
      object.user
    end
    
    def post
      object.post
    end
  end
end
