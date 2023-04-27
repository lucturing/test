require 'rails_helper'

describe Mutations::SendSms do
  let(:phone_number) { '1231231234' }
  let(:user) { create(:user, phone_number: phone_number) }
  let(:ctx) { { current_user: user } }
  let(:subject) { described_class.new(object: nil, context: ctx, field: nil) }

  describe '#resolve' do
    context 'without an authenticated user' do
      let(:ctx) { {} }

      it 'returns an error response' do
        expect(subject.resolve(message_type: 'applink')).to eq OpenStruct.new(
             ok: false,
             errors: [
               { path: %w[attributes user], message: 'must be signed in' }
             ]
           )
      end
    end

    context 'with an authenticated user' do
      it 'safely handles a MissingPhoneNumberError' do
        expect_any_instance_of(Sms::AppLink).to receive(:deliver).and_raise(
          MissingPhoneNumberError
        )
        expect(subject.resolve(message_type: 'applink')).to eq OpenStruct.new(
             ok: false,
             errors: [
               {
                 path: %w[attributes user],
                 message: 'must have a valid phone number'
               }
             ]
           )
      end

      describe 'applink' do
        it 'delivers the app link' do
          applink = Sms::AppLink.new(user: user)
          expect(applink).to receive(:deliver)
          expect(Sms::AppLink).to receive(:new).with(
            user: user
          ).and_return applink
          expect(subject.resolve(message_type: 'applink')).to eq OpenStruct.new(
               ok: true,
               errors: []
             )
        end
      end
    end
  end
end
