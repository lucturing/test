require 'rails_helper'

RSpec.describe Alloy::Utils do
  describe '.deep_redact' do
    let(:ssn) { '123456789' }
    let(:data) do
      {
        'Lexis Nexis Instant ID' => [
          {
            'response' => {
              'Header' => {
                'Status' => 0,
                'TransactionId' => '71397557R122648'
              },
              'Result' => {
                'SSNInfo' => {
                  'Valid' => 'G',
                  'IssuedEndDate' => {
                    'Day' => '31',
                    'Year' => '1991',
                    'Month' => '12'
                  },
                  'IssuedLocation' => 'Virginia',
                  'IssuedStartDate' => {
                    'Day' => '01',
                    'Year' => '1991',
                    'Month' => '01'
                  }
                },
                'UniqueId' => '151809235901',
                'InputEcho' => {
                  'DOB' => {
                    'Day' => '29',
                    'Year' => '1990',
                    'Month' => '12'
                  },
                  'SSN' => ssn,
                  'Name' => {
                    'Last' => 'Bojangles',
                    'First' => 'Mr'
                  },
                  'Email' => 'test@askzeta.com',
                  'Channel' => nil,
                  'Passport' => {
                    'Number' => '',
                    'Country' => '',
                    'ExpirationDate' => nil,
                    'MachineReadableLine1' => '',
                    'MachineReadableLine2' => ''
                  },
                  'DOBRadius' => 1,
                  'HomePhone' => '4341110000',
                  'OwnOrRent' => nil,
                  'UseDOBFilter' => true,
                  'ApplicationDateTime' => {
                    'Day' => '1',
                    'Year' => '2021',
                    'Month' => '9',
                    'Hour24' => '13',
                    'Minute' => '56',
                    'Second' => '43'
                  }
                }
              }
            }
          }
        ]
      }
    end

    it 'redacts ssn' do
      expect(
        described_class.deep_redact(data)['Lexis Nexis Instant ID'].first[
          'response'
        ][
          'Result'
        ][
          'InputEcho'
        ][
          'SSN'
        ]
      ).to eq('REDACTED')
    end
  end
end
