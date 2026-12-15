module Api
  module Admin
    class LogsController < ApplicationController
      before_action :require_authenticated_user
      before_action :require_admin_user

      def index
        response.headers["Cache-Control"] = "no-store"
        render json: { data: AdminLogReader.call(lines: params[:lines]) }
      rescue SystemCallError, IOError
        render json: { message: "Application logs are temporarily unavailable. Please try again." }, status: :service_unavailable
      end
    end
  end
end
