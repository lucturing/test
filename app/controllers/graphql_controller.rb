class GraphqlController < ApplicationController
  include AuthenticateUser

  # Ignore CSRF, rely on some auth token
  protect_from_forgery except: %i[execute]

  def execute
    return need_to_sign_in_response unless authenticate!

    query = params[:query]
    variables = ensure_hash(params[:variables])
    operation_name = params[:operationName]
    result =
      WasabiSchema.execute(
        query,
        variables: variables,
        context: context,
        operation_name: operation_name
      )
    render json: result
  end

  private

  # Handle form data, JSON body, or a blank value
  def ensure_hash(ambiguous_param)
    case ambiguous_param
    when String
      ambiguous_param.present? ? ensure_hash(JSON.parse(ambiguous_param)) : {}
    when Hash, ActionController::Parameters
      ambiguous_param
    when nil
      {}
    else
      raise ArgumentError, "Unexpected parameter: #{ambiguous_param}"
    end
  end

  def context
    @context ||=
      {
        current_user: current_user,
        current_admin: current_admin,
        app_version: request.headers['HTTP_APPVERSION'],
        cookies: cookies,
        ip: request&.ip, # needed for graph-attack
        request_ip: request&.ip,
        user_agent: request&.user_agent,
        log_params: {
          ip_address: request&.ip,
          browser: request&.user_agent,
          conversation_id: cookies[:conversation_id]
        }
      }.with_indifferent_access
  end

  def need_to_sign_in_response
    # this will throw an Apollo network error because it's a malformed GraphQL response
    # we then hook into that to use Apollo's onError callback to handle the error
    render json: { ZETA_ERROR: 'EXPIRED_TOKEN' }
  end
end
