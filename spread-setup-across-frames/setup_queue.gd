class_name SetupQueue
extends Node
## The lesson. A list of jobs that spreads set-up work over frames.
##
## Each frame the queue runs jobs from the front and reads the clock after each one. When BUDGET_USEC is spent it stops, and carries on next frame. A job may return
## an Array of smaller jobs: they go to the front of the list, in order. cancel() empties the list, for when the scene changes. Left out: merging repeated requests,
## threads and shader warm-up.

## How long the queue may work in one frame, in microseconds: four milliseconds.
const BUDGET_USEC := 4000

## What a frame of work looked like: the time it took, the jobs it ran and the jobs still waiting. The graph and the log both read this.
signal frame_done(usec: int, ran: int, left: int)

var jobs: Array[Callable] = []
## False holds the list as it is: the jobs wait, and nothing runs.
var running := false


func add(job: Callable) -> void:
	jobs.append(job)


func _process(_delta: float) -> void:
	if not running or jobs.is_empty():
		return
	var start := Time.get_ticks_usec()
	var ran := 0
	while not jobs.is_empty():
		if Time.get_ticks_usec() - start >= BUDGET_USEC:
			break
		var job: Callable = jobs.pop_front()
		if not job.is_valid():
			continue
		var smaller: Variant = job.call()
		ran += 1
		if smaller is Array:
			var front: Array[Callable] = []
			front.assign(smaller)
			front.append_array(jobs)
			jobs = front
	frame_done.emit(Time.get_ticks_usec() - start, ran, jobs.size())


## The scene changed: nothing waiting in the list belongs to it any more.
func cancel() -> void:
	jobs.clear()
