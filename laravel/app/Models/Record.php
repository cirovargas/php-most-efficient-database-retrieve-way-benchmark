<?php

declare(strict_types=1);

namespace App\Models;

use Illuminate\Database\Eloquent\Model;

class Record extends Model
{
    protected $table = 'records';

    public $timestamps = false;

    protected $fillable = ['name', 'email', 'age', 'score', 'active', 'created_at'];
}
