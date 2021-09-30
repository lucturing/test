require 'mock_redis'

RedisClassy.redis =
  if Rails.env.test?
    MockRedis.new
  else
    Redis.new(ssl_params: { verify_mode: OpenSSL::SSL::VERIFY_NONE })
  end
