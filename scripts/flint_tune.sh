#!/bin/sh

#
# Packet steering
#
uci set network.globals.packet_steering='1'
uci commit network

#
# SQM
# set to piece of cake for my use case - no torrents or whatever
#
uci set sqm.@queue[0].qdisc='cake'
uci set sqm.@queue[0].script='piece_of_cake.qos'
uci commit sqm

#
# IRQ balancing
#
opkg update
opkg install irqbalance

uci set irqbalance.@irqbalance[0].enabled='1'
uci commit irqbalance

/etc/init.d/irqbalance enable
/etc/init.d/irqbalance restart
/etc/init.d/sqm restart
