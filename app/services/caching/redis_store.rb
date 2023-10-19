module Caching
  class RedisStore < RedisClassy
    def fetch(expire_in: nil, &block)
      return read if read.present?
      block&.call.tap { |new_value| write(new_value, expire_in: expire_in) }
    end

    def write(value, expire_in: nil)
      pipelined do
        set value
        expire expire_in if expire_in.present?
      end
    end

    def read
      result = get
      result.is_a?(Redis::Future) ? result.value.presence : result.presence
    end

    def delete
      del
      true
    end
  end
end
