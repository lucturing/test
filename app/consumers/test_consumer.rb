# frozen_string_literal: true

class TestConsumer < ApplicationConsumer
  def consume
    messages.each do |message|
      SystemLog.create(
        event: 'kafka test topic triggered',
        data: message.payload
      )
    end
  end
end
