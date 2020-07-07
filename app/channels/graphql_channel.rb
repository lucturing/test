class GraphqlChannel < ApplicationCable::Channel
  def subscribed
    @subscription_ids = []
  end

  def unsubscribed
    @subscription_ids.each do |sid|
      WasabiSchema.subscriptions.delete_subscription(sid)
    end
  end

  def execute(data)
    query = data['query']
    variables = ensure_hash(data['variables'])
    operation_name = data['operationName']
    context = {
      current_user: current_user,
      current_user_id: current_user.id,
      channel: self
    }.with_indifferent_access

    result =
      WasabiSchema.execute(
        {
          query: query,
          variables: variables,
          context: context,
          operation_name: operation_name
        }
      )
    payload = { result: result.to_h, more: result.subscription? }

    if result.context[:subscription_id]
      @subscription_ids << context[:subscription_id]
    end
    transmit(payload)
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
end
