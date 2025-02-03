class ApplicationController < ActionController::Base
  before_action :set_sentry_context
  layout 'public'

  def index
    redirect_to admin_path if current_admin && current_admin.is_a?(Admin)
  end

  def ping
    render status: :ok, json: { ok: true }
  end

  private

  def set_sentry_context
    Sentry.set_user(id: session[:current_user_id], email: current_user&.email)

    Sentry.configure_scope do |scope|
      scope.set_context('params', params)
      scope.set_context('url', request.url)
    end
  end
end
