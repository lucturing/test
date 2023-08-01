require 'rails_helper'

RSpec.describe ZetaPay::TagIssuer do
  let!(:user) { create :user, :with_partner, :with_account }
  let(:account) { user.accounts.first }
  let!(:current_tag) { create :zeta_tag, name: 'kevs-onlyfeet', user: user }
  subject { described_class.new(user: user, name: 'Phibbonacci Code') }

  describe '#process' do
    it 'creates a tag for the specified user' do
      expect(subject.process).to have_attributes(
        class: ZetaTag,
        name: 'phibbonacci-code',
        user: user
      )
    end

    context 'when a tag with that name already exists for another user' do
      let!(:existing) { create :zeta_tag, name: 'phibbonacci-code' }

      it 'does not create a new tag' do
        expect { subject.process }.not_to change(ZetaTag, :count)
      end

      it 'populates errors' do
        expect(subject.process).to be false
        expect(subject.errors).to eq [{ name: 'That tag is not available.' }]
      end

      it 'does not deactivate the existing tag' do
        expect { subject.process }.not_to change { existing.reload.deleted_at }
      end
    end

    context 'when a tag with that name already exists for the user' do
      let!(:existing) do
        create :zeta_tag,
               name: 'phibbonacci-code',
               user: user,
               deleted_at: Time.current
      end

      it 'does not create a new tag' do
        expect { subject.process }.not_to change(ZetaTag, :count)
      end

      it 'activates the existing tag' do
        expect { subject.process }.to change {
          existing.reload.deleted_at
        }.to nil
      end

      it 'deactivates the other tags' do
        expect { subject.process }.to change {
          current_tag.reload.deleted_at
        }.to be_present
      end

      it 'returns the existing tag' do
        expect(subject.process).to eq existing
      end
    end
  end
end
