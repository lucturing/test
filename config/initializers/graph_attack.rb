GraphAttack.configure do |config|
  config.redis_client =
    Redis.new(ssl_params: { verify_mode: OpenSSL::SSL::VERIFY_NONE })
end
