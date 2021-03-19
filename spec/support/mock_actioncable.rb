# Shamelessly stolen from https://github.com/rmosolgo/graphql-ruby/blob/master/spec/graphql/subscriptions/action_cable_subscriptions_spec.rb
class MockActionCable
  class MockChannel
    def initialize
      @mock_broadcasted_messages = []
    end

    attr_reader :mock_broadcasted_messages

    def stream_from(stream_name, coder: nil, &block)
      # Rails uses `coder`, we don't
      block ||= ->(msg) { @mock_broadcasted_messages << msg }
      MockActionCable.mock_stream_for(stream_name).add_mock_channel(self, block)
    end
  end

  class MockStream
    def initialize
      @mock_channels = {}
    end

    def add_mock_channel(channel, handler)
      @mock_channels[channel] = handler
    end

    def mock_broadcast(message)
      @mock_channels.each do |channel, handler|
        handler && handler.call(message)
      end
    end
  end

  class << self
    def clear_mocks
      @mock_streams = {}
    end

    def server
      self
    end

    def broadcast(stream_name, message)
      stream = @mock_streams[stream_name]
      stream && stream.mock_broadcast(message)
    end

    def mock_stream_for(stream_name)
      @mock_streams[stream_name] ||= MockStream.new
    end

    def get_mock_channel
      MockChannel.new
    end

    def mock_stream_names
      @mock_streams.keys
    end
  end
end
