class Api::DataIngestController < Api::BaseController
  skip_before_action :require_api_client

  def log
    log =
      ExternalApiLog.create(
        context: 'data_log',
        code: params[:code],
        service: params[:service],
        response_data: params.except(:event, :message),
        status: params[:status],
        status_code: params[:status_code],
        source_id: params[:source_id],
        source_type: params[:source_type]
      )
    render status: 200, json: log.attributes.to_json
  end
end
