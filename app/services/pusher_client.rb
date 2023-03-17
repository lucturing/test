class PusherClient
  def new
    self
  end

  def trigger(channel:, message:, data: {})
    if ENV['PUSHER_APP_ID'].present?
      client.trigger(channel, message, data)
      return true
      ### channel info requesting consumes a message
      # so if i check the channel to see if anyone is in it
      # theres 1, then i trigger event, theres 2.
      # i may as well just trigger it not caring about
      # receipt cuz im always gonna be sending a message
      # anyways.
      #
      # channel_data = client.channel_info(channel, {})
      # if channel_data[:occupied]
      #   client.trigger(channel, message, data)
      #   return true
      # else
      #   return false
      # end
    else
      return false
    end
  rescue Pusher::HTTPError, Pusher::Error
    return false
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
