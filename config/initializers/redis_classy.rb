require 'mock_redis'

RedisClassy.redis = Rails.env.test? ? MockRedis.new : Redis.new
