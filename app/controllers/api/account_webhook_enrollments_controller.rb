class Api::AccountWebhookEnrollmentsController < Api::BaseController
  def create
    source = Account.find_by(id: params[:id])
    unless source
      return(
        render status: 404, json: { error: 'id must be present and valid ' }
      )
    end

    unless ApiClientTracking.exists?(source: source, api_client: api_client)
      ApiClientTracking.create(source: source, api_client: api_client)
    end
    render status: 200, json: { ok: true }
  end

  def destroy
    source = Account.find_by(id: params[:id])
    unless source
      return(
        render status: 404, json: { error: 'id must be present and valid ' }
      )
    end

    ApiClientTracking.where(source: source, api_client: api_client).map(
      &:deactivate!
    )

    render status: 200, json: { ok: true }
  end
end
