require 'rails_helper'

RSpec.describe Api::AccountsController, type: :controller do
  let!(:api_client) { create(:api_client) }
  let!(:account) { create(:account) }
  let(:user) { account.users.first }

  describe 'GET #index' do
    it 'returns the expected response if the user has no accounts' do
      user2 = create(:user, pfm_user: create(:pfm_user))
      get :index,
          {
            params: {
              client_id: api_client.client_id,
              client_secret: api_client.client_secret,
              user_token: user2.email
            }
          }
      expect(response.status).to eq 200
      expect(response.body).to eq({ accounts: [] }.to_json)
    end

    it 'returns the expected response if the user has accounts' do
      get :index,
          {
            params: {
              client_id: api_client.client_id,
              client_secret: api_client.client_secret,
              user_token: user.email
            }
          }
      expect(response.status).to eq 200
      expect(response.body).to eq(
        {
          accounts: [
            {
              id: account.id,
              available_balance_in_cents: 0,
              current_balance_in_cents: 0,
              mask: account.mask,
              name: 'Zeta Joint Cards Account'
            }
          ]
        }.to_json
      )
    end
  end

  describe 'GET #show' do
    it 'returns the expected data' do
      get :show,
          {
            params: {
              client_id: api_client.client_id,
              client_secret: api_client.client_secret,
              user_token: user.email,
              id: account.id
            }
          }
      expect(response.status).to eq 200
      expect(response.body).to eq(
        {
          id: account.id,
          available_balance_in_cents: 0,
          current_balance_in_cents: 0,
          mask: account.mask,
          name: 'Zeta Joint Cards Account'
        }.to_json
      )
    end
  end
end
