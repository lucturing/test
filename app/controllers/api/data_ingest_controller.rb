class Api::DataIngestController < Api::BaseController
  skip_before_action :require_api_client
  skip_before_action :require_current_user

  def log
    log =
      ExternalApiLog.create(
        context: 'data_log',
        code: params[:code],
        service: params[:service],
        response_data: params.except(:event, :message, :code, :status, :status_code, :source_id, :source_type),
        status: params[:status],
        status_code: params[:status_code],
        source_id: params[:source_id],
        source_type: params[:source_type]
      )
    render status: 200, json: log.attributes.to_json
  end
end


curl -X POST 'https://bp-preprod.askzeta.com/api/data_ingest/log' -H "Content-Type: application/json" -d '{"code": "kevin-testing, "foo": "bar"}'  
