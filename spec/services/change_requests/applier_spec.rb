require 'rails_helper'

RSpec.describe ChangeRequests::Applier do
  let(:admin) { create :admin }
  let!(:user) { create :user, :with_partner, :with_account }
  let!(:profile) do
    user.profile.tap do |p|
      p.update(
        street_address_1: legal_address.street_line_1,
        street_address_2: legal_address.street_line_2,
        city: legal_address.city,
        state: legal_address.state,
        zipcode: legal_address.postal_code,
        mailing_street_address_1: mailing_address.street_line_1,
        mailing_street_address_2: mailing_address.street_line_2,
        mailing_city: mailing_address.city,
        mailing_state: mailing_address.state,
        mailing_zipcode: mailing_address.postal_code
      )
    end
  end
  let(:legal_address) { build :address }
  let(:mailing_address) { build :address }
  let(:new_address) { build :address }
  let(:request) { create :info_change_request, user: user, apply_to: apply_to }

  subject { described_class.new(request: request, approved_by: admin) }

  before do
    request.update(
      street_address_1: new_address.street_line_1,
      street_address_2: new_address.street_line_2,
      city: new_address.city,
      state: new_address.state,
      zipcode: new_address.postal_code,
      mailing_street_address_1: new_address.street_line_1,
      mailing_street_address_2: new_address.street_line_2,
      mailing_city: new_address.city,
      mailing_state: new_address.state,
      mailing_zipcode: new_address.postal_code
    )
  end

  describe '#process' do
    context 'applying to legal address' do
      let(:apply_to) { ['legal'] }

      it 'applies changes to profile' do
        expect { subject.process }.to change { profile.reload.address }
          .from(legal_address)
          .to(new_address)
      end

      it 'does not apply mailing changes' do
        expect { subject.process }.to_not(
          change { profile.reload.mailing_address.to_hash }
        )
      end

      it 'marks the change request as approved' do
        expect { subject.process }.to change {
            [request.reload.status, request.approved_at, request.approved_by]
          }
          .from(['pending', nil, nil])
          .to(['approved', a_kind_of(Time), admin])
      end

      it 'records a system log' do
        expect { subject.process }.to change { SystemLog.count }.by(1)

        expect(SystemLog.last).to have_attributes(
          context: 'admin_action',
          event: 'admin_change_request_applied',
          message: 'Change request for legal applied',
          source: user,
          data: {
            'legal' => {
              'changed_to' => {
                'city' => new_address.city,
                'postal_code' => new_address.postal_code,
                'state' => new_address.state,
                'street_line_1' => new_address.street_line_1,
                'street_line_2' => new_address.street_line_2
              },
              'previous' => {
                'city' => legal_address.city,
                'postal_code' => legal_address.postal_code,
                'state' => legal_address.state,
                'street_line_1' => legal_address.street_line_1,
                'street_line_2' => legal_address.street_line_2
              }
            }
          },
          creator: admin
        )
      end

      it 'sends the user an email'
    end

    context 'applying to mailing address' do
      let(:apply_to) { ['mailing'] }

      it 'applies changes to profile' do
        expect { subject.process }.to change { profile.reload.mailing_address }
          .from(mailing_address)
          .to(new_address)
      end

      it 'does not apply mailing changes' do
        expect { subject.process }.to_not(
          change { profile.reload.address.to_hash }
        )
      end

      it 'records a system log' do
        expect { subject.process }.to change { SystemLog.count }.by(1)

        expect(SystemLog.last).to have_attributes(
          context: 'admin_action',
          event: 'admin_change_request_applied',
          message: 'Change request for mailing applied',
          source: user,
          data: {
            'mailing' => {
              'changed_to' => {
                'city' => new_address.city,
                'postal_code' => new_address.postal_code,
                'state' => new_address.state,
                'street_line_1' => new_address.street_line_1,
                'street_line_2' => new_address.street_line_2
              },
              'previous' => {
                'city' => mailing_address.city,
                'postal_code' => mailing_address.postal_code,
                'state' => mailing_address.state,
                'street_line_1' => mailing_address.street_line_1,
                'street_line_2' => mailing_address.street_line_2
              }
            }
          },
          creator: admin
        )
      end
    end
  end
end
