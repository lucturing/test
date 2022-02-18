class TempRequestLogger
  def initialize(app)
    @app = app
  end

  def call(env)
    request = ActionDispatch::Request.new env
    started_on = Time.now
    begin
      status, _, _ = response = @app.call(env)
      log(env, status, started_on, Time.now, request.body)
    rescue Exception => exception
      status = determine_status_code_from_exception(exception)
      log(env, status, started_on, Time.now, exception)
      raise exception
    end

    response
  end

  def log(env, status, started_on, ended_on, exception = nil, body)
    url = env['REQUEST_URI']
    path = env['PATH_INFO']
    time_spent = ended_on - started_on
    request_method = env['REQUEST_METHOD']
    http_host = env['HTTP_HOST']
    str = env['rack.input'].read

    json =
      begin
        JSON.parse(str)
      rescue StandardError
        ''
      end

    Rails
      .logger
      .tagged('Anna') do
        Rails.logger.info(
          "#{request_method} #{path}: #{time_spent} #{json['operationName']} #{json['variables']}"
        )
      end
  rescue Exception => exception
    Rails.logger.error(exception.message)
  end

  def determine_status_code_from_exception(exception)
    exception_wrapper = ActionDispatch::ExceptionWrapper.new(nil, exception)
    exception_wrapper.status_code
  rescue StandardError
    500
  end
end
