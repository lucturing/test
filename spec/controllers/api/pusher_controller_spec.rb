require 'rails_helper'

RSpec.describe Api::PusherController, type: :controller do
  let!(:api_client) { create(:api_client) }
  let!(:account) { create(:account) }
  let(:user) { account.users.first }

  describe 'POST #auth' do
    context 'Channel private-accountUpdate' do
      it 'authorizes Pusher if the user has access to the account' do
        expect_any_instance_of(Pusher::Client).to receive(:authenticate)
          .with("private-accountUpdate-#{account.id}", '123')
          .and_return({ auth: 'abc123' })
        post :auth,
             params: {
               channel_name: "private-accountUpdate-#{account.id}",
               socket_id: '123',
               user_token: user.email
             }
        expect(response.status).to eq 200
        expect(response.body).to eq({ auth: 'abc123' }.to_json)
      end

      it 'does not authorize if the user does not have access to the account' do
        u2 = create(:user)
        expect_any_instance_of(Pusher::Client).to_not receive(:authenticate)
        post :auth,
             params: {
               channel_name: "private-accountUpdate-#{account.id}",
               socket_id: '123',
               user_token: u2.email
             }
        expect(response.status).to eq 403
        expect(response.body).to eq({ auth: nil }.to_json)
      end
    end

    context 'Channel private-fundingOptions' do
      it 'authorizes Pusher if the channel id matches the user id' do
        expect_any_instance_of(Pusher::Client).to receive(:authenticate)
          .with("private-fundingOptions-#{user.id}", '123')
          .and_return({ auth: 'abc123' })
        post :auth,
             params: {
               channel_name: "private-fundingOptions-#{user.id}",
               socket_id: '123',
               user_token: user.email
             }
        expect(response.status).to eq 200
        expect(response.body).to eq({ auth: 'abc123' }.to_json)
      end

      it 'does not authorize if the user id does not match the channel id' do
        u2 = create(:user)
        expect_any_instance_of(Pusher::Client).to_not receive(:authenticate)
        post :auth,
             params: {
               channel_name: "private-fundingOptions-#{user.id}",
               socket_id: '123',
               user_token: u2.email
             }
        expect(response.status).to eq 403
        expect(response.body).to eq({ auth: nil }.to_json)
      end
    end

    context 'Channel private-comingUp' do
      it 'authorizes Pusher if the channel id matches the user id' do
        expect_any_instance_of(Pusher::Client).to receive(:authenticate)
          .with("private-comingUp-#{user.id}", '123')
          .and_return({ auth: 'abc123' })
        post :auth,
             params: {
               channel_name: "private-comingUp-#{user.id}",
               socket_id: '123',
               user_token: user.email
             }
        expect(response.status).to eq 200
        expect(response.body).to eq({ auth: 'abc123' }.to_json)
      end

      it 'does not authorize if the user id does not match the channel id' do
        u2 = create(:user)
        expect_any_instance_of(Pusher::Client).to_not receive(:authenticate)
        post :auth,
             params: {
               channel_name: "private-comingUp-#{user.id}",
               socket_id: '123',
               user_token: u2.email
             }
        expect(response.status).to eq 403
        expect(response.body).to eq({ auth: nil }.to_json)
      end
    end

    context 'Channel private-teamFeatures' do
      let(:team) { create(:team, members: [user]) }

      it 'authorizes Pusher if the user has access to the team' do
        expect_any_instance_of(Pusher::Client).to receive(:authenticate)
          .with("private-teamFeatures-#{team.id}", '123')
          .and_return({ auth: 'abc123' })
        post :auth,
             params: {
               channel_name: "private-teamFeatures-#{team.id}",
               socket_id: '123',
               user_token: user.email
             }
        expect(response.status).to eq 200
        expect(response.body).to eq({ auth: 'abc123' }.to_json)
      end

      it 'does not authorize if the user does not have access to the team' do
        u2 = create(:user)
        expect_any_instance_of(Pusher::Client).to_not receive(:authenticate)
        post :auth,
             params: {
               channel_name: "private-teamFeatures-#{team.id}",
               socket_id: '123',
               user_token: u2.email
             }
        expect(response.status).to eq 403
        expect(response.body).to eq({ auth: nil }.to_json)
      end
    end

    context 'Channel private-conversations' do
      it 'authorizes Pusher if the channel id matches the user id' do
        expect_any_instance_of(Pusher::Client).to receive(:authenticate)
          .with("private-conversations-#{user.id}", '123')
          .and_return({ auth: 'abc123' })
        post :auth,
             params: {
               channel_name: "private-conversations-#{user.id}",
               socket_id: '123',
               user_token: user.email
             }
        expect(response.status).to eq 200
        expect(response.body).to eq({ auth: 'abc123' }.to_json)
      end

      it 'does not authorize if the user id does not match the channel id' do
        u2 = create(:user)
        expect_any_instance_of(Pusher::Client).to_not receive(:authenticate)
        post :auth,
             params: {
               channel_name: "private-conversations-#{user.id}",
               socket_id: '123',
               user_token: u2.email
             }
        expect(response.status).to eq 403
        expect(response.body).to eq({ auth: nil }.to_json)
      end
    end

    context 'Channel private-conversations' do
      let!(:convo) { create(:conversation, users: [user]) }

      it 'authorizes Pusher if the channel id matches the user id' do
        expect_any_instance_of(Pusher::Client).to receive(:authenticate)
          .with("private-conversation-#{convo.id}", '123')
          .and_return({ auth: 'abc123' })
        post :auth,
             params: {
               channel_name: "private-conversation-#{convo.id}",
               socket_id: '123',
               user_token: user.email
             }
        expect(response.status).to eq 200
        expect(response.body).to eq({ auth: 'abc123' }.to_json)
      end

      it 'does not authorize if the user id does not match the channel id' do
        u2 = create(:user)
        expect_any_instance_of(Pusher::Client).to_not receive(:authenticate)
        post :auth,
             params: {
               channel_name: "private-conversation-#{convo.id}",
               socket_id: '123',
               user_token: u2.email
             }
        expect(response.status).to eq 403
        expect(response.body).to eq({ auth: nil }.to_json)
      end
    end

    context 'Channel private-tax-filings' do
      it 'authorizes Pusher if the channel id matches the user id' do
        expect_any_instance_of(Pusher::Client).to receive(:authenticate)
          .with("private-tax-filings-#{user.id}", '123')
          .and_return({ auth: 'abc123' })
        post :auth,
             params: {
               channel_name: "private-tax-filings-#{user.id}",
               socket_id: '123',
               user_token: user.email
             }
        expect(response.status).to eq 200
        expect(response.body).to eq({ auth: 'abc123' }.to_json)
      end

      it 'does not authorize if the user id does not match the channel id' do
        u2 = create(:user)
        expect_any_instance_of(Pusher::Client).to_not receive(:authenticate)
        post :auth,
             params: {
               channel_name: "private-tax-filings-#{user.id}",
               socket_id: '123',
               user_token: u2.email
             }
        expect(response.status).to eq 403
        expect(response.body).to eq({ auth: nil }.to_json)
      end
    end
  end
end
