# frozen_string_literal: true

module Types
  class MutationType < Types::BaseObject
    # User mutations
    field :create_user, mutation: Mutations::CreateUser
    
    # Post mutations
    field :create_post, mutation: Mutations::CreatePost
    
    # Comment mutations
    field :create_comment, mutation: Mutations::CreateComment
  end
end
