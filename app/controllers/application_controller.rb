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
    begin
      Raven.extra_context(params: params.as_json, url: request.url)
    rescue ActionDispatch::Http::Parameters::ParseError, JSON::ParserError
      Raven.extra_context(
        params: 'Could not include params; JSON parser error',
        url: request.url
      )
    end
  end
end
