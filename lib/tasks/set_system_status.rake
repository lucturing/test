require 'optparse'

desc 'Set the global system status'
task :set_system_status, %i[msg level] => [:environment] do |t, args|
  ARGV.each do |a|
    task a.to_sym do
    end
  end

  options = {}
  opts = OptionParser.new
  opts.banner = 'Usage: rake set_system_status [options]'
  opts.on('-m', '--message MESSAGE', 'Set the message') do |m|
    options[:msg] = m
  end
  opts.on('-l', '--level LEVEL', 'Set the level') { |l| options[:level] = l }
  args = opts.order!(ARGV) {}
  opts.parse!(args)
  puts "Setting system status:  #{options[:msg]}"
  SystemFeature.set(feature: 'platform_status_message', value: options[:msg])
  puts "Setting system level  #{options[:level]}"
  SystemFeature.set(feature: 'platform_status_level', value: options[:level])
  PusherClient.new.trigger(
    channel: 'system-status',
    message: 'system status changed'
  )
end

desc 'Clear the global system status'
task clear_system_status: :environment do
  puts 'Resolving system status...'
  SystemFeature.set(feature: 'platform_status_message', value: nil)
  puts 'Resolving system level...'
  SystemFeature.set(feature: 'platform_status_level', value: nil)
  PusherClient.new.trigger(
    channel: 'system-status',
    message: 'system status changed'
  )
end
