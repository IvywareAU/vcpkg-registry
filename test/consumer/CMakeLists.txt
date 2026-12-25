# Builds the consumer program from the Targetcore release being tested.
# check.cmake passes its location in CONSUMER_SOURCE.
cmake_minimum_required(VERSION 3.24)
project(IvywarePortConsumer LANGUAGES C)

find_package(Targetcore CONFIG REQUIRED)

add_executable(consumer "${CONSUMER_SOURCE}")
target_link_libraries(consumer PRIVATE Targetcore::targetcore Msgcore::msgcore)
