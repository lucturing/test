require 'csv'
file_path = File.join Rails.root, '/lib/runners/to_check_realtime_balances.csv'
csv = CSV.parse(File.read(file_path), headers: true)
clients = {
  'lcb' => PlaidApi::Base.new(keyset: 'lcb'),
  'zeta' => PlaidApi::Base.new(keyset: 'zeta')
}
results =
  csv.each_with_object({ success: [], failure: [] }) do |row, memo|
    token = row['plaid_access_token']
    client = clients[row['plaid_client']]
    begin
      puts "Fetching #{token}..."
      resp = client.accounts_api.get(token)
      resp.accounts.present? ? memo[:failure] << token : memo[:success] << token
    rescue *PlaidApi::Base::RESCUABLE => e
      puts "Plaid error: #{e}"
      memo[:failure] << token
    end
  end

puts "Failures: #{results[:failure].count}"
puts "Successes: #{results[:success].count}"
