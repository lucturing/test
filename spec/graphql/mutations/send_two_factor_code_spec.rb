require 'rails_helper'
include GraphQL::TestHelpers

describe Mutations::SendTwoFactorCode do
  let(:phone_number) { '1231231234' }
  let(:user) { create(:user, phone_number: phone_number) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  context 'user not logged in' do
    let(:ctx) { {} }

    it 'returns ok: false and error' do
      response = subject.resolve(user_id: '9654321', delivery_method: 'sms')
      expect(response.ok).to be false
      expect(response.errors).to eq [
           { path: %w[attributes user], message: 'could not be found' }
         ]
    end
  end

  context 'sms delivery method' do
    let(:response) do
      subject.resolve(user_id: user.id.to_s, delivery_method: 'sms')
    end
    let(:sms_double) do
      instance_double('Sms::TwoFactorCode', deliver: double(:twilio_resp))
    end

    before do
      allow(Sms::TwoFactorCode).to receive(:new)
        .with(user: user)
        .and_return(sms_double)
    end

    it 'delivers the sms' do
      expect(sms_double).to receive(:deliver)
      expect(response.ok).to be true
    end

    context 'user has no phone number' do
      let(:phone_number) { nil }
      before do
        allow(Sms::TwoFactorCode).to receive(:new)
          .with(user: user)
          .and_call_original
      end

      it 'returns ok: false and error' do
        expect(response.ok).to be false
        expect(response.errors).to eq [
             {
               message: 'must have a valid phone number',
               path: %w[attributes user]
             }
           ]
      end
    end

    context 'Twilio client failure' do
      let(:sms_double) { instance_double('Sms::TwoFactorCode', deliver: false) }

      it 'returns ok: false and error' do
        expect(response.ok).to be false
        expect(response.errors).to eq [
             {
               message: 'could not send code',
               path: %w[attributes twoFactorCode]
             }
           ]
      end
    end
  end

  context 'email delivery method' do
    let(:response) do
      subject.resolve(user_id: user.id.to_s, delivery_method: 'email')
    end
    let(:mailer_double) { double('2fa mailer') }

    it 'sends the email' do
      expect(UserMailer).to receive(:two_factor_code)
        .with(user: user)
        .and_return(mailer_double)
      expect(mailer_double).to receive(:deliver)
      expect(response.ok).to be true
    end
  end

  describe 'integration' do
    let(:query_string) { <<-GRAPHQL }
        mutation sendTwoFactorCode($input: SendTwoFactorCodeInput!) {
          sendTwoFactorCode(input: $input) {
            ok
            errors {
              path
              message
            }
          }
        }
      GRAPHQL

    let(:response) do
      mutation(
        query_string,
        variables: {
          input: {
            user_id: user.id.to_s,
            delivery_method: 'sms'
          }
        },
        context: {
          current_user: user
        }
      )
    end

    let(:sms_double) do
      instance_double('Sms::TwoFactorCode', deliver: double(:twilio_resp))
    end

    before do
      allow(Sms::TwoFactorCode).to receive(:new)
        .with(user: user)
        .and_return(sms_double)
    end

    it 'should return the expected response' do
      expect(response.data['sendTwoFactorCode']['ok']).to be true
      expect(response.data['sendTwoFactorCode']['errors']).to eq []
    end
  end
end
