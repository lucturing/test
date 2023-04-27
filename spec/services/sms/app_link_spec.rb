require 'rails_helper'

RSpec.describe Sms::AppLink do
  let(:first_name) { 'Bob' }
  let(:phone_number) { '1231231234' }
  let(:user) do
    create(:user, phone_number: phone_number, first_name: first_name)
  end

  let(:subject) { described_class.new(user: user) }

  describe '#new' do
    it 'expects a user argument' do
      expect { described_class.new }.to raise_error ArgumentError
      expect { subject }.to_not raise_error
    end
  end

  describe '#body' do
    it 'returns the expected string' do
      expect(
        subject.body
      ).to eq "Bob, your financial life just got easier. Here's a link to download the Zeta Card app. #{subject.app_store_link}"
    end
  end

  describe '#app_store_link' do
    it 'returns the correct url in production environments' do
      expect(ENV).to receive(:[])
        .at_least(1)
        .times
        .with('SERVER_ENV').and_return 'production'
      expect(subject.app_store_link).to eq 'https://card.askzeta.com/appstore'
    end

    it 'returns the correct url in non-production environments' do
      expect(
        subject.app_store_link
      ).to eq 'https://card-preprod.askzeta.com/appstore'
    end
  end

  describe '#deliver' do
    it 'raises an error if the user doesnt have a phone number' do
      user.update(phone_number: '')
      expect { subject.deliver }.to raise_error MissingPhoneNumberError
    end

    it 'delivers the message to the TwilioClient for delivery' do
      expect(TwilioClient).to receive(:send).with(
        to: phone_number,
        message: subject.body
      )
      subject.deliver
    end

    it 'logs the sms delivery' do
      expect { subject.deliver }.to change(SmsLog, :count).by(1)
      log = SmsLog.order(:id).last
      expect(log.recipient).to eq user
      expect(log.phone_number).to eq phone_number
      expect(log.message).to eq subject.body
    end
  end
end
