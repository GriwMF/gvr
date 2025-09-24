# frozen_string_literal: true

module Mutations
  class CreateUser < BaseMutation
    # Return fields
    field :user, Types::UserType, null: true
    field :errors, [String], null: false
    
    # Arguments
    argument :name, String, required: true
    argument :email, String, required: true
    argument :bio, String, required: false
    argument :avatar_url, String, required: false
    
    def resolve(name:, email:, bio: nil, avatar_url: nil)
      user = User.new(
        name: name,
        email: email,
        bio: bio,
        avatar_url: avatar_url
      )
      
      if user.save
        {
          user: user,
          errors: []
        }
      else
        {
          user: nil,
          errors: user.errors.full_messages
        }
      end
    end
  end
end
