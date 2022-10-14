class PusherClient
  def new
    self
  end

  def trigger(channel:, message:, data: {})
    if ENV['PUSHER_APP_ID'].present?
      channel_data = client.channel_info(channel, {})
      if channel_data[:occupied]
        client.trigger(channel, message, data)
        return true
      else
        return false
      end
    else
      return false
    end
  end

  def client
    @client ||=
      Pusher::Client.new(
        app_id: ENV['PUSHER_APP_ID'],
        key: ENV['PUSHER_KEY'],
        secret: ENV['PUSHER_SECRET'],
        cluster: ENV['PUSHER_CLUSTER']
      )
  end
end
