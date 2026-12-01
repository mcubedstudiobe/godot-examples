shader_type canvas_item;
// One shard of the broken number. Every shard is a copy of the number's Label; this shader throws away everything
// that is nearer to another shard's seed point, so the copies tile the number exactly and each one keeps only its
// own jagged piece.

const int SHARDS = 6;
uniform vec2 seeds[SHARDS];
uniform int index = 0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	float mine = distance(local, seeds[index]);
	for (int i = 0; i < SHARDS; i++) {
		if (i != index && distance(local, seeds[i]) < mine) {
			discard;
		}
	}
}
