require 'rails_helper'

RSpec.describe Api::TransactionsController, type: :controller do
  let!(:api_client) { create(:api_client) }
  let!(:account) { create(:account) }
  let!(:tx) { create(:tran, account: account) }
  let(:user) { account.users.first }

  describe 'GET #index' do
    it 'returns the expected response' do
      get :index,
          {
            params: {
              client_id: api_client.client_id,
              client_secret: api_client.client_secret,
              user_token: user.email,
              account_id: account.id
            }
          }
      expect(response.status).to eq 200
      expect(response.body).to eq(
        {
          transactions: [
            {
              id: tx.id,
              amount_in_cents: tx.amount_in_cents,
              name: tx.name,
              description: tx.description,
              occurred_at: tx.occurred_at,
              category: 'other expense',
              pending: false
            }
          ],
          error: nil
        }.to_json
      )
    end

    it 'respects the provided from date' do
      tx.update(occurred_at: 1.day.ago)
      get :index,
          {
            params: {
              client_id: api_client.client_id,
              client_secret: api_client.client_secret,
              user_token: user.email,
              account_id: account.id,
              from: Date.current.iso8601
            }
          }
      expect(response.status).to eq 200
      expect(response.body).to eq({ transactions: [], error: nil }.to_json)
    end

    it 'respects the provided to date' do
      get :index,
          {
            params: {
              client_id: api_client.client_id,
              client_secret: api_client.client_secret,
              user_token: user.email,
              account_id: account.id,
              to: 1.day.ago.iso8601
            }
          }
      expect(response.status).to eq 200
      expect(response.body).to eq({ transactions: [], error: nil }.to_json)
    end

    it 'gracefully handles a bad from formatting' do
      get :index,
          {
            params: {
              client_id: api_client.client_id,
              client_secret: api_client.client_secret,
              user_token: user.email,
              account_id: account.id,
              from: '2020-02-31'
            }
          }
      expect(response.status).to eq 404
      expect(response.body).to eq(
        {
          transactions: [],
          error: 'from date must be a valid date in format YYYY-MM-DD'
        }.to_json
      )
    end

    it 'gracefully handles a bad from formatting' do
      get :index,
          {
            params: {
              client_id: api_client.client_id,
              client_secret: api_client.client_secret,
              user_token: user.email,
              account_id: account.id,
              to: '2020-02-31'
            }
          }
      expect(response.status).to eq 404
      expect(response.body).to eq(
        {
          transactions: [],
          error: 'to date must be a valid date in format YYYY-MM-DD'
        }.to_json
      )
    end
  end
end
