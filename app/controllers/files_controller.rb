class FilesController < ApplicationController
  def upload
    return render status: 401, body: nil unless params[:id] && params[:token]
  end

  def statement
    return render status: 401, body: nil unless params[:id] && params[:token]

    statement = Statement.find_by(id: params[:id], access_token: params[:token])

    return render status: 404, body: nil unless statement

    response = nil

    connection =
      Faraday.new(url: statement.url) do |connection|
        connection.adapter Faraday.default_adapter
        connection.basic_auth(
          ENV.fetch('TP_API_KEY'),
          ENV.fetch('TP_API_SECRET')
        )
        connection.options[:open_timeout] = 5
        connection.options[:timeout] = 15
      end

    begin
      response =
        connection.get do |req|
          req.headers['Content-Type'] = 'application/json'
        end
    rescue Faraday::ConnectionFailed, Faraday::TimeoutError => e
      Raven.capture_message(e)
    end

    unless response || response.status != 200
      return(
        render status: 503,
               body:
                 'That statement is currently unavailable. Please try again later. If the problem persists, please contact vip@askzeta.com'
      )
    end
    send_data response.body,
              filename: "#{statement.scope}_statement_#{statement.date}.pdf",
              type: :pdf
  end
end
