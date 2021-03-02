require 'rails_helper'

RSpec.describe Api::AccountWebhookEnrollmentsController, type: :controller do
  let!(:api_client) { create(:api_client) }
  let!(:account) { create(:account) }
  let(:user) { account.users.first }

  describe 'POST #create' do
    it 'creates a tracking for the specified account' do
      expect(account.api_client_trackings.count).to eq 0
      post :create,
           {
             params: {
               client_id: api_client.client_id,
               client_secret: api_client.client_secret,
               user_token: user.email,
               id: account.id
             }
           }
      expect(response.status).to eq 200
      expect(response.body).to eq({ ok: true }.to_json)
      expect(
        account.reload.api_client_trackings.last.api_client
      ).to eq api_client
    end

    it 'safely handles an existing tracking for the specified account' do
      account.api_client_trackings.create(api_client: api_client)
      expect {
        post :create,
             {
               params: {
                 client_id: api_client.client_id,
                 client_secret: api_client.client_secret,
                 user_token: user.email,
                 id: account.id
               }
             }
      }.to_not change(ApiClientTracking, :count)
      expect(response.status).to eq 200
      expect(response.body).to eq({ ok: true }.to_json)
      expect(
        account.reload.api_client_trackings.last.api_client
      ).to eq api_client
    end
  end

  describe 'DELETE #destroy' do
    it 'deletes the tracking' do
      account.api_client_trackings.create(api_client: api_client)
      expect {
        delete :destroy,
               {
                 params: {
                   client_id: api_client.client_id,
                   client_secret: api_client.client_secret,
                   user_token: user.email,
                   id: account.id
                 }
               }
      }.to_not change(ApiClientTracking, :count)
      expect(response.status).to eq 200
      expect(response.body).to eq({ ok: true }.to_json)
      expect(
        account.reload.api_client_trackings.last.deactivated_at
      ).to_not eq nil
    end
  end
end
