# frozen_string_literal: true

module Api
  module V1
    class BaseController < ApplicationController
      # Skip CSRF protection for API endpoints
      skip_before_action :verify_authenticity_token
      
      # Set JSON as default response format
      before_action :set_default_format
      
      # Handle common exceptions
      rescue_from ActiveRecord::RecordNotFound, with: :not_found
      rescue_from ActiveRecord::RecordInvalid, with: :unprocessable_entity
      rescue_from ActionController::ParameterMissing, with: :bad_request
      
      protected
      
      def set_default_format
        request.format = :json
      end
      
      def render_success(data, status: :ok, meta: {})
        render json: {
          success: true,
          data: data,
          meta: meta
        }, status: status
      end
      
      def render_error(message, status: :unprocessable_content, errors: [])
        render json: {
          success: false,
          message: message,
          errors: errors
        }, status: status
      end
      
      def render_validation_errors(record)
        render_error(
          "Validation failed",
          errors: record.errors.full_messages
        )
      end
      
      private
      
      def not_found(exception)
        render_error("Record not found", status: :not_found)
      end
      
      def unprocessable_entity(exception)
        render_validation_errors(exception.record)
      end
      
      def bad_request(exception)
        render_error(exception.message, status: :bad_request)
      end
      
    end
  end
end
