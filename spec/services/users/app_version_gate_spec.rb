require 'rails_helper'

RSpec.describe Users::AppVersionGate do
  describe '#access_permitted?' do
    it 'returns false if either instantiation argument is nil' do
      expect(
        described_class.new(required_version: nil, user_version: nil)
          .access_permitted?
      ).to be false

      expect(
        described_class.new(required_version: '1.0.0', user_version: nil)
          .access_permitted?
      ).to be false

      expect(
        described_class.new(required_version: nil, user_version: '1.0.0')
          .access_permitted?
      ).to be false
    end

    it 'returns false if the user version number is less than the requirement' do
      expect(
        described_class.new(required_version: '1.0.1', user_version: '1.0.0')
          .access_permitted?
      ).to be false
    end

    it 'returns true if the user version number is equal to or more than than the requirement' do
      expect(
        described_class.new(required_version: '1.0.1', user_version: '1.0.1')
          .access_permitted?
      ).to be true

      expect(
        described_class.new(required_version: '1.0.1', user_version: '2.1.0')
          .access_permitted?
      ).to be true
    end

    context 'when a max version is provided' do
      it 'returns false if the user version number is greater than the max version' do
        expect(
          described_class.new(
            required_version: '1.0.1',
            user_version: '2.0.0',
            max_version: '1.9.0'
          ).access_permitted?
        ).to be false
      end

      it 'returns true if the user version number is equal to or less than the max version' do
        expect(
          described_class.new(
            required_version: '1.0.1',
            user_version: '1.9.0',
            max_version: '2.0.0'
          ).access_permitted?
        ).to be true

        expect(
          described_class.new(
            required_version: '1.0.1',
            user_version: '2.0.0',
            max_version: '2.0.0'
          ).access_permitted?
        ).to be true
      end
    end
  end
end
