class ApplicationController < ActionController::Base
  before_action :set_raven_context
  layout 'public'

  def index
    redirect_to admin_path if current_admin && current_admin.is_a?(Admin)
  end

  def ping
    render status: :ok, json: { ok: true }
  end

  private

  def set_raven_context
    Raven.user_context(id: session[:current_user_id]) # or anything else in session
    Raven.extra_context(params: params.to_unsafe_h, url: request.url)
  end
end
